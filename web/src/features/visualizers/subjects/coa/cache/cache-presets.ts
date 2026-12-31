/** Preset address traces for the cache visualizer (book-anchored first entry). */
import type { CachePreset } from "./cache-controls";
import { cacheMachine, type CacheState } from "./cache-machine";
import type { StepDraft } from "../../../core/step.types";

/** Runs a preset as one film: optional reconfigure, then threaded accesses. */
export function runPresetTrace(preset: CachePreset): { steps: StepDraft<CacheState>[]; endState: CacheState } {
  let cur = cacheMachine.initial();
  const drafts: StepDraft<CacheState>[] = [];
  if (preset.config) {
    const first = cacheMachine.apply(cur, { type: "configure", config: preset.config });
    drafts.push(...first.steps);
    cur = first.endState;
  }
  for (const a of preset.addresses) {
    const res = cacheMachine.apply(cur, { type: "access", address: a });
    drafts.push(...res.steps);
    cur = res.endState;
  }
  return { steps: drafts, endState: cur };
}

export const PRESET_TRACES: CachePreset[] = [
  {
    // P&H §5.3 worked example: 8 one-word lines, refs 22,26,22,26,16,3,16,18,16
    // (byte addresses here are ref × 4 since one word = 4 bytes, block = 1 word).
    name: "Textbook trace", label: "The book's example: 8 direct-mapped lines, refs 22,26,22,26,16,3,16,18,16",
    addresses: [88, 104, 88, 104, 64, 12, 64, 72, 64],
    config: { sizeBytes: 32, blockSize: 4, ways: 1 },
  },
  { name: "Conflict misses (direct)", label: "Two hot blocks, one set — replay me in direct-mapped mode", addresses: [0, 128, 0, 128, 0, 128] },
  { name: "Spatial locality", label: "Sequential bytes inside one block", addresses: [64, 65, 66, 67, 96, 97, 64] },
  { name: "Working set", label: "A small loop over three blocks", addresses: [0, 32, 64, 0, 32, 64, 0] },
];
