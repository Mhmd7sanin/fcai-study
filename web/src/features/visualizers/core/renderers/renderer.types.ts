/**
 * Snapshot shapes consumed by the core renderers (docs/visualizers/01 §6).
 * A machine's state either IS one of these shapes or carries one as a
 * field (`view`) that its page hands to the matching renderer.
 * Renderers never import subject machines.
 */
import type { VizTone } from "../color-roles";

/* ---------------- Timeline (Gantt / pipeline waves / fault timelines) ---------------- */
export interface TimelineSegment {
  id: string;
  start: number;
  end: number;
  label: string;
  tone: VizTone;
  /** Non-process time with a dedicated visual treatment, such as switch overhead. */
  variant?: "context-switch";
}
export interface TimelineLane {
  id: string;
  label: string;
  segments: readonly TimelineSegment[];
}
export interface TimelineSnapshot {
  lanes: readonly TimelineLane[];
  /** Exclusive upper bound of the time axis, in the same units as segment starts. */
  axisMax: number;
  /** Optional playhead position (current cycle/time). Clipped segments grow to it. */
  cursor?: number;
}

/* ---------------- Grid (frames, cache sets, page tables, blocks) ---------------- */
export interface GridCellDatum {
  id: string;
  label: string;
  sublabel?: string;
  tone?: VizTone;
  dimmed?: boolean;
  badge?: string;
}
export interface GridSnapshot {
  cells: readonly GridCellDatum[];
  columns: number;
}

/* ---------------- Tree ---------------- */
export type TreeFill = "red" | "black" | "plain" | VizTone;
export interface TreeViewNode {
  id: string;
  label: string;
  sublabel?: string;
  fill?: TreeFill;
  /** NIL leaf sentinel: rendered as a small diamond, excluded from emphasis. */
  nil?: boolean;
  /** "L"/"R" shown on the edge from this node's parent. */
  edgeLabel?: "L" | "R";
  children: readonly TreeViewNode[];
}

/* ---------------- FSM (states + tokens) ---------------- */
export interface FsmNodeDatum { id: string; label: string; x: number; y: number }
export interface FsmEdgeDatum { id: string; from: string; to: string; label?: string; bend?: number }
export interface FsmTokenDatum { id: string; label: string; nodeId: string; tone: VizTone }
export interface FsmSnapshot {
  nodes: readonly FsmNodeDatum[];
  edges: readonly FsmEdgeDatum[];
  tokens: readonly FsmTokenDatum[];
}

/* ---------------- DAG / positioned graph ---------------- */
export interface DagNodeDatum {
  id: string; label: string; sublabel?: string; x: number; y: number; tone?: VizTone;
}
export interface DagEdgeDatum { id: string; from: string; to: string; label?: string; active?: boolean }
export interface DagSnapshot {
  nodes: readonly DagNodeDatum[];
  edges: readonly DagEdgeDatum[];
}

export interface RendererCommonProps {
  highlight: readonly string[];
  pivotId?: string;
  /** prefers-reduced-motion: renderers must cut instead of interpolate. */
  instant?: boolean;
}
