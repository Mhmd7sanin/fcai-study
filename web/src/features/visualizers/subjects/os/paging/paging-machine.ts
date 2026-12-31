/**
 * Paging translation machine (OS Ch 8.5/8.6 + TLB bridge to Ch 9.2).
 * Pure: logical address -> split -> page-table walk -> physical address.
 * See docs/visualizers/04-os-visualization-map.md.
 */
import { draft, type OpResult, type StepDraft, type VizMachine } from "../../../core/step.types";
import { DEFAULT_CONFIG, offsetBits, splitAddress } from "./paging-geometry";

export { DEFAULT_CONFIG, offsetBits, physicalAddress, splitAddress } from "./paging-geometry";

export interface PagingConfig {
  pageSize: number; // power of two
  numPages: number;
  numFrames: number;
  /** pageTable[p] = frame number, or null when the page is not loaded. */
  pageTable: readonly (number | null)[];
}

export type PagingOp =
  | { type: "configure"; config: PagingConfig }
  | { type: "translate"; address: number };

export interface LastTranslation {
  address: number;
  page: number;
  offset: number;
  frame: number | null;
  physical: number | null;
  tlbHit: boolean;
}

export interface PagingState {
  config: PagingConfig;
  last: LastTranslation | null;
  hits: number;
  faults: number;
  translations: number;
  tlbHits: number;
  tlb: readonly number[]; // page numbers currently cached in the TLB (most-recent last)
  tlbSize: number;
}


const clone = (s: PagingState): PagingState => ({
  ...s,
  config: { ...s.config, pageTable: [...s.config.pageTable] },
  last: s.last ? { ...s.last } : null,
  tlb: [...s.tlb],
});

export function validateAddress(address: number, config: PagingConfig): string | null {
  if (!Number.isInteger(address) || address < 0) return "Address must be a whole number ≥ 0.";
  if (address >= config.pageSize * config.numPages)
    return `Address ${address} is outside the ${config.pageSize * config.numPages}-byte logical space.`;
  return null;
}

export const pagingMachine: VizMachine<PagingState, PagingOp> = {
  initial: () => ({
    config: { ...DEFAULT_CONFIG, pageTable: [...DEFAULT_CONFIG.pageTable] },
    last: null, hits: 0, faults: 0, translations: 0, tlbHits: 0, tlb: [], tlbSize: 2,
  }),
  apply(from, op) {
    const steps: StepDraft<PagingState>[] = [];
    const state = clone(from);
    const emit = (kind: string, narration: StepDraft<PagingState>["narration"], weight: number, highlight: string[] = [], pivotId?: string) =>
      steps.push(draft({ kind, state: clone(state), narration, highlight, weight, pivotId }));

    if (op.type === "configure") {
      state.config = { ...op.config, pageTable: [...op.config.pageTable] };
      state.last = null;
      state.hits = 0;
      state.faults = 0;
      state.translations = 0;
      state.tlbHits = 0;
      state.tlb = [];
      emit("paging.configure", {
        title: "New translation setup",
        body: `Page size ${op.config.pageSize} bytes, ${op.config.numPages} logical pages. The page table below shows which frame each page occupies — a dash means the page is not in memory.`,
        why: "Paging never moves pages around while a program runs (unlike variable partitioning) — it only changes what the page table says.",
      }, 1);
      const result: OpResult<PagingState> = { steps, endState: state };
      return result;
    }

    const { address } = op;
    state.translations += 1;
    const { pageSize, pageTable } = state.config;
    const bits = offsetBits(pageSize);
    const { page, offset } = splitAddress(address, pageSize);
    const binary = address.toString(2).padStart(Math.log2(pageSize * state.config.numPages), "0");
    const pageBits = binary.slice(0, binary.length - bits);
    const offsetBitsStr = binary.slice(binary.length - bits);

    emit("paging.split", {
      title: `Split address ${address}`,
      body: `In binary, ${address} is ${binary}. The top ${binary.length - bits} bit(s) (${pageBits}) are the page number — page ${page}. The low ${bits} bit(s) (${offsetBitsStr}) are the offset within the page — byte ${offset}. Page size ${pageSize} means ${bits} offset bits.`,
    }, 1.3, [`addr-page`]);

    const tlbHit = state.tlb.includes(page);
    if (tlbHit) state.tlbHits += 1;
    if (tlbHit) {
      state.tlb = [...state.tlb.filter((p) => p !== page), page];
      emit("paging.tlb-hit", {
        title: `TLB hit — page ${page} cached`,
        body: `Page ${page} is in the TLB, so the frame is known without walking the page table in memory. That saves a memory access on every reference.`,
        why: "A TLB hit turns two memory accesses (page table + data) into one. This is the same hit/miss idea as CPU caches in CAO Ch 5.",
      }, 1.1, [`tlb-${page}`]);
    } else {
      emit("paging.walk", {
        title: `Walk the page table → page ${page}`,
        body: `Page ${page} is not in the TLB, so the hardware reads entry ${page} of the page table from memory. ${pageTable[page] === null ? "That entry says the page is not loaded." : `That entry points to frame ${pageTable[page]}.`}`,
        why: "Without a TLB, every single memory reference costs two accesses: one to translate, one to actually read or write.",
      }, 1.5, [`pt-${page}`]);
    }

    const frame = pageTable[page];
    if (frame === null || frame === undefined) {
      state.faults += 1;
      state.last = { address, page, offset, frame: null, physical: null, tlbHit: false };
      emit("paging.fault", {
        title: `Page fault on page ${page}`,
        body: `Page ${page} is not in any frame. The OS must load it from disk into a free (or newly emptied) frame, update this entry, and restart the instruction. That whole story is the demand-paging visualizer in Ch 9.`,
        why: "Demand paging loads pages on first use. The fault is not an error — it is the mechanism that makes virtual memory work.",
      }, 1.7, [`pt-${page}`], `pt-${page}`);
    } else {
      const physical = frame * pageSize + offset;
      state.hits += 1;
      if (!tlbHit) state.tlb = [...state.tlb.filter((p) => p !== page), page].slice(-state.tlbSize);
      state.last = { address, page, offset, frame, physical, tlbHit };
      emit("paging.hit", {
        title: `Physical address ${physical}`,
        body: `Page ${page} lives in frame ${frame}. Physical address = frame × page size + offset = ${frame} × ${pageSize} + ${offset} = ${physical}. The offset bits pass through unchanged — only the page number is translated.`,
        why: "This is why page size does not change program behavior: the hardware swaps the page bits for the frame bits and copies the offset verbatim.",
      }, 1.5, [`pt-${page}`, `fr-${frame}`], `fr-${frame}`);
    }
    const result: OpResult<PagingState> = { steps, endState: state };
    return result;
  },
};
