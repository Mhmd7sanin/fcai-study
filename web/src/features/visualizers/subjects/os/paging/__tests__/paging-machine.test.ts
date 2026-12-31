import { describe, expect, it } from "vitest";
import {
  pagingMachine, splitAddress, physicalAddress, validateAddress, DEFAULT_CONFIG,
  type PagingConfig,
} from "../paging-machine";

const translate = (state: ReturnType<typeof pagingMachine.initial>, address: number) =>
  pagingMachine.apply(state, { type: "translate", address });

describe("paging machine — golden traces", () => {
  it("translates 70 (page 2, offset 6, frame 3) to physical 102", () => {
    const init = pagingMachine.initial();
    const { steps, endState } = translate(init, 70);
    expect(steps.map((s) => s.kind)).toEqual(["paging.split", "paging.walk", "paging.hit"]);
    expect(endState.last).toMatchObject({ page: 2, offset: 6, frame: 3, physical: 102 });
    expect(endState.hits).toBe(1);
    expect(steps[1].highlight).toContain("pt-2");
    expect(steps[2].highlight).toContain("fr-3");
  });

  it("second access to the same page is a TLB hit with no walk", () => {
    const first = translate(pagingMachine.initial(), 70).endState;
    const { steps } = translate(first, 71);
    expect(steps.map((s) => s.kind)).toEqual(["paging.split", "paging.tlb-hit", "paging.hit"]);
  });

  it("TLB eviction: pages 2,0,3 (capacity 2) evict page 2", () => {
    let s = pagingMachine.initial();
    s = translate(s, 70).endState; // page 2
    s = translate(s, 5).endState; // page 0
    s = translate(s, 100).endState; // page 3 -> TLB [0,3]
    const { steps } = translate(s, 70);
    expect(steps.map((x) => x.kind)).toContain("paging.walk");
  });

  it("unloaded page faults and counts once", () => {
    const { steps, endState } = translate(pagingMachine.initial(), 33); // page 1 -> null
    expect(steps.map((s) => s.kind)).toEqual(["paging.split", "paging.walk", "paging.fault"]);
    expect(endState.last?.physical).toBeNull();
    expect(endState.faults).toBe(1);
    expect(endState.hits).toBe(0);
  });

  it("configure resets counters and TLB", () => {
    const used = translate(pagingMachine.initial(), 70).endState;
    const cfg: PagingConfig = { pageSize: 16, numPages: 8, numFrames: 4, pageTable: [0, 1, 2, 3, null, null, null, null] };
    const { steps, endState } = pagingMachine.apply(used, { type: "configure", config: cfg });
    expect(steps[0].kind).toBe("paging.configure");
    expect(endState.hits).toBe(0);
    expect(endState.tlb).toEqual([]);
    expect(endState.config.pageSize).toBe(16);
  });

  it("counts translations and TLB hits for the EAT hit ratio (Ch 8)", () => {
    let s = pagingMachine.initial();
    s = translate(s, 70).endState; // walk + hit
    expect(s.translations).toBe(1);
    expect(s.tlbHits).toBe(0);
    s = translate(s, 71).endState; // TLB hit (same page)
    expect(s.translations).toBe(2);
    expect(s.tlbHits).toBe(1);
    s = translate(s, 5).endState; // walk (page 0)
    expect(s.tlbHits).toBe(1);
    // EAT book check with alpha = 1/3, t_TLB=20, t_mem=100:
    // 1/3*(120) + 2/3*(220) = 186.7ns — machine counters feed the page panel.
    const alpha = s.tlbHits / s.translations;
    expect(alpha * (20 + 100) + (1 - alpha) * (20 + 200)).toBeCloseTo(186.7, 1);
  });

  it("validates address range against the logical space", () => {
    expect(validateAddress(-1, DEFAULT_CONFIG)).toMatch(/whole number/);
    expect(validateAddress(256, DEFAULT_CONFIG)).toMatch(/logical space/);
    expect(validateAddress(255, DEFAULT_CONFIG)).toBeNull();
  });
});

describe("paging machine — oracle parity", () => {
  it("physical address matches the independent formula over the whole space", () => {
    for (const pageSize of [16, 32, 64]) {
      const cfg: PagingConfig = {
        pageSize, numPages: 8, numFrames: 4,
        pageTable: [3, null, 1, 0, 2, null, 1, 3],
      };
      for (let addr = 0; addr < pageSize * 8; addr++) {
        const { page, offset } = splitAddress(addr, pageSize);
        const frame = cfg.pageTable[page];
        const expected = frame === null ? null : frame * pageSize + offset;
        expect(physicalAddress(addr, cfg)).toBe(expected);
        // The machine agrees with the oracle on every step snapshot.
        const { steps } = pagingMachine.apply(
          { ...pagingMachine.initial(), config: cfg },
          { type: "translate", address: addr },
        );
        const lastStep = steps.at(-1)!;
        expect(lastStep.state.last?.physical).toBe(expected);
        expect(lastStep.state.last?.page).toBe(page);
      }
    }
  });
});
