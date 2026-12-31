import { describe, expect, it } from "vitest";
import {
  cacheMachine, numSets, splitCacheAddress, validateCacheConfig,
  type CacheConfig, type CacheState,
} from "../cache-machine";

const DIRECT: CacheConfig = { sizeBytes: 256, blockSize: 32, ways: 1 }; // 8 sets
const TWO_WAY: CacheConfig = { sizeBytes: 256, blockSize: 32, ways: 2 }; // 4 sets

const configure = (config: CacheConfig) =>
  cacheMachine.apply(cacheMachine.initial(), { type: "configure", config }).endState;

const access = (s: CacheState, address: number) =>
  cacheMachine.apply(s, { type: "access", address });

function mulberry32(seed: number) {
  return () => { // deterministic PRNG so fuzz failures reproduce exactly
    seed |= 0; seed = (seed + 0x6d2b79f5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

describe("cache machine — golden traces", () => {
  it("direct-mapped: miss, hit, conflict eviction, miss again", () => {
    let s = configure(DIRECT);
    let r = access(s, 0); // block 0 -> set 0
    expect(r.steps.map((x) => x.kind)).toEqual(["cache.split", "cache.probe-miss", "cache.fill"]);
    s = r.endState;
    expect(s.misses).toBe(1);

    r = access(s, 1); // same block, offset 1
    expect(r.steps.map((x) => x.kind)).toEqual(["cache.split", "cache.hit"]);
    s = r.endState;
    expect(s.hits).toBe(1);
    expect(s.last).toMatchObject({ hit: true, tag: 0, index: 0, offset: 1 });

    r = access(s, 256); // block 8 -> set 0, tag 1: evicts block 0
    s = r.endState;
    expect(s.last).toMatchObject({ hit: false, tag: 1, index: 0, evictedTag: 0 });
    expect(s.sets[0][0]).toMatchObject({ valid: true, tag: 1 });

    r = access(s, 0); // block 0 again: conflict miss, evicts tag 1
    s = r.endState;
    expect(s.last).toMatchObject({ hit: false, evictedTag: 1 });
    expect(s.misses).toBe(3);
    expect(s.hits).toBe(1);
  });

  it("2-way set-associative keeps both conflicting blocks resident", () => {
    let s = configure(TWO_WAY); // 4 sets
    s = access(s, 0).endState;
    s = access(s, 128).endState;
    expect(s.sets[0]).toHaveLength(2);
    expect(s.sets[0].every((l) => l.valid)).toBe(true);
    const r = access(s, 0);
    expect(r.steps.map((x) => x.kind)).toContain("cache.hit");
    expect(r.endState.last?.way).toBe(0);
  });

  it("LRU evicts the least-recently-used way in a full set", () => {
    let s = configure(TWO_WAY);
    s = access(s, 0).endState;
    s = access(s, 128).endState;
    s = access(s, 256).endState; // set0 tag2 -> evicts tag0 (older)
    expect(s.last).toMatchObject({ evictedTag: 0, tag: 2 });
    s = access(s, 128).endState;
    s = access(s, 384).endState; // block12 -> set0 tag3
    expect(s.last).toMatchObject({ evictedTag: 2, tag: 3 });
  });

  it("fully associative: one set, any block lands in any way", () => {
    const full: CacheConfig = { sizeBytes: 256, blockSize: 32, ways: 8 };
    expect(numSets(full)).toBe(1);
    let s = configure(full);
    s = access(s, 0).endState;
    s = access(s, 992).endState;
    s = access(s, 512).endState;
    expect(s.sets[0].filter((l) => l.valid)).toHaveLength(3);
    expect(access(s, 0).steps.map((x) => x.kind)).toContain("cache.hit");
  });

  it("textbook trace (P&H §5.3): 8 one-word lines, refs 22,26,22,26,16,3,16,18,16", () => {
    let s = configure({ sizeBytes: 32, blockSize: 4, ways: 1 });
    const refs = [22, 26, 22, 26, 16, 3, 16, 18, 16];
    const outcomes: boolean[] = [];
    for (const ref of refs) {
      const r = access(s, ref * 4);
      outcomes.push(r.endState.last!.hit);
      s = r.endState;
    }
    expect(outcomes).toEqual([false, false, true, true, false, false, true, false, true]);
    expect(s.hits).toBe(4);
    expect(s.misses).toBe(5);
    expect(s.sets[0][0]).toMatchObject({ valid: true, tag: 2 });
    expect(s.sets[2][0]).toMatchObject({ valid: true, tag: 2 });
    expect(s.sets[3][0]).toMatchObject({ valid: true, tag: 0 });
    expect(s.sets[6][0]).toMatchObject({ valid: true, tag: 2 });
  });

  it("validates impossible geometries", () => {
    expect(validateCacheConfig({ sizeBytes: 100, blockSize: 32, ways: 2 })).toMatch(/divide evenly/);
    expect(validateCacheConfig({ sizeBytes: 64, blockSize: 32, ways: 4 })).toMatch(/larger than the whole cache/);
    expect(validateCacheConfig(TWO_WAY)).toBeNull();
  });
});

describe("cache machine — split + fuzz", () => {
  it("tag/index/offset always reconstruct the address", () => {
    const configs: CacheConfig[] = [
      { sizeBytes: 128, blockSize: 16, ways: 1 },
      { sizeBytes: 256, blockSize: 32, ways: 2 },
      { sizeBytes: 512, blockSize: 64, ways: 4 },
      { sizeBytes: 256, blockSize: 16, ways: 16 },
    ];
    for (const cfg of configs) {
      const sets = numSets(cfg);
      for (let addr = 0; addr < 1024; addr += 7) {
        const { tag, index, offset } = splitCacheAddress(addr, cfg);
        expect(((tag * sets + index) * cfg.blockSize) + offset).toBe(addr);
        expect(index).toBeLessThan(sets);
        expect(offset).toBeLessThan(cfg.blockSize);
      }
    }
  });

  it("fuzz: tags stay unique per set and counters match outcomes", () => {
    const rand = mulberry32(7);
    let s = configure(TWO_WAY);
    let hits = 0;
    let misses = 0;
    for (let i = 0; i < 300; i++) {
      const addr = Math.floor(rand() * 1024);
      const r = access(s, addr);
      s = r.endState;
      if (s.last!.hit) hits++; else misses++;
      expect(s.hits).toBe(hits);
      expect(s.misses).toBe(misses);
      for (const set of s.sets) {
        const tags = set.filter((l) => l.valid).map((l) => l.tag);
        expect(new Set(tags).size).toBe(tags.length);
      }
        if (s.last!.hit) {
        expect(s.sets[s.last!.index].some((l) => l.valid && l.tag === s.last!.tag)).toBe(true);
      }
    }
  });
});
