/**
 * Visualizer registry — the ONLY place subjects register visualizers.
 * Metadata only (server-safe): page components are code-split by
 * viz-loader.tsx so this file can be imported anywhere (routes,
 * gallery, params) without pulling player/motion code into bundles.
 * See docs/visualizers/01 §8. One row per shipped visualizer.
 */

export type VizRendererKind = "timeline" | "grid" | "fsm" | "tree" | "dag" | "array";

export interface VizDefinition {
  id: string;
  subjectId: string;
  chapterId?: string;
  title: string;
  blurb: string;
  renderer: VizRendererKind;
}

export const VISUALIZERS: readonly VizDefinition[] = [
  {
    id: "os-process-states",
    subjectId: "os",
    chapterId: "ch3",
    title: "Process State Machine",
    blurb: "Fire lifecycle events (admit, dispatch, I/O wait…) and watch P1–P3 glide through New → Ready → Running → Waiting → Terminated — illegal moves are refused with a reason.",
    renderer: "fsm",
  },
  {
    id: "os-cpu-scheduling",
    subjectId: "os",
    chapterId: "ch6",
    title: "CPU Scheduling Player",
    blurb: "FCFS, SJF, SRTF, Round-Robin and Priority on your own process table: a narrated Gantt chart with ready queue and waiting/turnaround metrics.",
    renderer: "timeline",
  },
  {
    id: "os-paging",
    subjectId: "os",
    chapterId: "ch8",
    title: "Paging & TLB Translator",
    blurb: "Split a logical address into page + offset, walk the page table (or hit the TLB), and watch the physical address form — page faults included.",
    renderer: "grid",
  },
  {
    id: "coa-pipeline",
    subjectId: "coa",
    chapterId: "ch4",
    title: "Pipeline & Hazards Wave",
    blurb: "Five-stage IF→WB wave for your instruction list: ALU forwarding narrated live, load-use hazards costing exactly one bubble.",
    renderer: "timeline",
  },
  {
    id: "coa-cache",
    subjectId: "coa",
    chapterId: "ch5",
    title: "Cache Mapping Player",
    blurb: "Direct-mapped, set-associative or fully-associative: split addresses into tag/index/offset, probe sets, and feel conflict misses evict hot blocks.",
    renderer: "grid",
  },
];

export function getVisualizer(id: string): VizDefinition | undefined {
  return VISUALIZERS.find((v) => v.id === id);
}

export function visualizersForSubject(subjectId: string): VizDefinition[] {
  return VISUALIZERS.filter((v) => v.subjectId === subjectId);
}
