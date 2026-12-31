/**
 * Core contracts for every visualizer (see docs/visualizers/01-core-engine-architecture.md).
 *
 * A visualizer is a PURE machine: `state + operation -> ordered steps`.
 * Each step carries an immutable state snapshot, so playback, scrubbing,
 * stepping backwards and golden-trace tests never recompute anything.
 * Machines must never import React, DOM, timers or Motion.
 */

export interface VizNarration {
  /** Short step title shown in the step list / narration heading (<= ~60 chars). */
  title: string;
  /** Student-facing explanation rendered under the stage. Values, not variables. */
  body: string;
  /** Optional deeper "why" shown on expand. */
  why?: string;
}

export interface VizStep<S> {
  /** 0-based position in the full trace (assigned by the player, not the machine). */
  index: number;
  /** Machine-defined step kind, e.g. "sched.dispatch". Tests assert sequences of these. */
  kind: string;
  /** Immutable snapshot of machine state AFTER this step. */
  state: S;
  narration: VizNarration;
  /** Element ids the renderer must emphasize this step (active role). */
  highlight: readonly string[];
  /** Single pivot element id (rotation pivot, eviction victim…) rendered with the pivot role. */
  pivotId?: string;
  /** Pseudocode line indexes to light up in the pseudocode pane. */
  codeLines?: readonly number[];
  /** Playback weight: 0.5 (glance) .. 3 (linger). Multiplied by base duration / speed. */
  weight: number;
}

/** What machines emit: a step without its player-assigned index. */
export type StepDraft<S> = Omit<VizStep<S>, "index">;

export interface OpResult<S> {
  steps: StepDraft<S>[];
  endState: S;
}

export interface VizMachine<S, Op> {
  initial(): S;
  apply(from: S, op: Op): OpResult<S>;
}

/** Small builder so machines stay declarative and <150 lines. */
export function draft<S>(
  partial: Omit<StepDraft<S>, "highlight" | "weight"> &
    Partial<Pick<StepDraft<S>, "highlight" | "weight">>,
): StepDraft<S> {
  return { highlight: [], weight: 1, ...partial };
}
