/**
 * Cache mapping machine (CAO Ch 5.3/5.4): direct-mapped, set-associative
 * (LRU) and fully-associative placement over a byte-addressed memory.
 * Pure machine — addresses are integers, sets/ways are plain arrays.
 */
import { draft, type OpResult, type StepDraft, type VizMachine } from "../../../core/step.types";
import { MEMORY_BYTES, numSets, splitCacheAddress } from "./cache-geometry";

export { MEMORY_BYTES, numSets, splitCacheAddress, validateCacheAddress, validateCacheConfig } from "./cache-geometry";

export interface CacheConfig {
  sizeBytes: number; // total cache data capacity
  blockSize: number; // bytes per block (power of two)
  ways: number; // 1 = direct-mapped, size/block = fully associative
}

export type CacheOp =
  | { type: "configure"; config: CacheConfig }
  | { type: "access"; address: number };

export interface CacheLine {
  valid: boolean;
  tag: number | null;
  blockNumber: number | null;
  lastUsed: number;
}

export interface LastAccess {
  address: number;
  tag: number;
  index: number;
  offset: number;
  hit: boolean;
  way: number;
  evictedTag: number | null;
}

export interface CacheState {
  config: CacheConfig;
  sets: CacheLine[][];
  hits: number;
  misses: number;
  tick: number;
  last: LastAccess | null;
}

export const DEFAULT_CACHE_CONFIG: CacheConfig = { sizeBytes: 256, blockSize: 32, ways: 2 };

function emptySets(config: CacheConfig): CacheLine[][] {
  return Array.from({ length: numSets(config) }, () =>
    Array.from({ length: config.ways }, () => ({ valid: false, tag: null, blockNumber: null, lastUsed: 0 })));
}

const clone = (s: CacheState): CacheState => ({
  ...s,
  config: { ...s.config },
  sets: s.sets.map((set) => set.map((l) => ({ ...l }))),
  last: s.last ? { ...s.last } : null,
});

export const cacheMachine: VizMachine<CacheState, CacheOp> = {
  initial: () => ({
    config: { ...DEFAULT_CACHE_CONFIG },
    sets: emptySets(DEFAULT_CACHE_CONFIG),
    hits: 0, misses: 0, tick: 0, last: null,
  }),
  apply(from, op) {
    const steps: StepDraft<CacheState>[] = [];
    const state = clone(from);
    const emit = (kind: string, narration: StepDraft<CacheState>["narration"], weight: number, highlight: string[] = [], pivotId?: string) =>
      steps.push(draft({ kind, state: clone(state), narration, highlight, weight, pivotId }));

    if (op.type === "configure") {
      state.config = { ...op.config };
      state.sets = emptySets(op.config);
      state.hits = 0;
      state.misses = 0;
      state.tick = 0;
      state.last = null;
      const sets = numSets(op.config);
      emit("cache.configure", {
        title: "Cache configured",
        body: `${op.config.sizeBytes} bytes, ${op.config.blockSize}-byte blocks, ${sets === 1 ? "fully associative (any block anywhere)" : op.config.ways === 1 ? "direct-mapped (1 way per set)" : `${op.config.ways}-way set-associative`}: ${sets} set(s). Every line starts invalid — the first access to any block is always a miss.`
          + (sets > 1 && op.config.ways === 1 ? " Watch for conflict misses when two hot blocks share an index." : ""),
      }, 1);
      return { steps, endState: state } satisfies OpResult<CacheState>;
    }

    const { address } = op;
    const { tag, index, offset, blockNumber, offsetBits, indexBits } = splitCacheAddress(address, state.config);
    const set = state.sets[index];
    const addrBits = Math.log2(MEMORY_BYTES);
    const binary = address.toString(2).padStart(addrBits, "0");
    const tagBitsStr = binary.slice(0, addrBits - indexBits - offsetBits);
    const indexBitsStr = indexBits > 0 ? binary.slice(addrBits - indexBits - offsetBits, addrBits - offsetBits) : "(none)";
    const offsetBitsStr = binary.slice(addrBits - offsetBits);

    emit("cache.split", {
      title: `Split address ${address}`,
      body: `Binary: ${binary}. Tag = ${tagBitsStr} (${tag}), index = ${indexBitsStr} (${index}), offset = ${offsetBitsStr} (${offset}). The index picks set ${index}; the tag will tell us whether the block we need is really there. Each line also carries a valid bit (V): V=1 means the tag is meaningful — at power-on V=0 everywhere, so early accesses must miss.`,
      why: "Direct-mapped caches have exactly one possible home per block — that is their speed, and also why conflicts happen (see the preset trace).",
    }, 1.3, [`set-${index}`]);

    const hitWay = set.findIndex((l) => l.valid && l.tag === tag);
    if (hitWay >= 0) {
      set[hitWay].lastUsed = ++state.tick;
      state.hits += 1;
      state.last = { address, tag, index, offset, hit: true, way: hitWay, evictedTag: null };
      emit("cache.hit", {
        title: `Hit in set ${index}, way ${hitWay}`,
        body: `Way ${hitWay} of set ${index} has tag ${tag} — the block is already here. Only the offset (${offset}) selects the byte inside the block. No memory access needed.`,
        why: "Hit rate is what cache performance is made of: AMAT = hit time + miss rate × miss penalty (CAO §5.4).",
      }, 1.5, [`line-${index}-${hitWay}`]);
      return { steps, endState: state } satisfies OpResult<CacheState>;
    }

    emit("cache.probe-miss", {
      title: `Miss — set ${index} does not hold tag ${tag}`,
      body: state.config.ways > 1
        ? `None of the ${state.config.ways} ways in set ${index} matches tag ${tag}. The whole block must be fetched from memory.`
        : `Set ${index} currently holds ${set[0].valid ? `tag ${set[0].tag}` : "nothing"} — block ${blockNumber} maps here but is not loaded. Fetch it from memory.`,
    }, 1.4, set.map((_, w) => `line-${index}-${w}`));

    let victim = set.findIndex((l) => !l.valid);
    if (victim < 0) victim = set.reduce((best, l, i) => (l.lastUsed < set[best].lastUsed ? i : best), 0);
    const evictedTag = set[victim].valid ? set[victim].tag : null;
    set[victim] = { valid: true, tag, blockNumber, lastUsed: ++state.tick };
    state.misses += 1;
    state.last = { address, tag, index, offset, hit: false, way: victim, evictedTag };
    emit("cache.fill", {
      title: `Block ${blockNumber} loaded into way ${victim}`,
      body: `Place tag ${tag} in set ${index}, way ${victim}${evictedTag !== null ? `, evicting tag ${evictedTag} (least recently used)` : ""}. The next access to byte ${offset} of this block will hit.`,
      why: state.config.ways === 1
        ? "In a direct-mapped cache there is no choice: one set, one way. Two popular blocks sharing an index evict each other forever — conflict misses."
        : "Replacement policy only matters when a set is full. LRU evicts whichever way was used least recently.",
    }, 1.6, [`line-${index}-${victim}`], `line-${index}-${victim}`);
    return { steps, endState: state } satisfies OpResult<CacheState>;
  },
};
