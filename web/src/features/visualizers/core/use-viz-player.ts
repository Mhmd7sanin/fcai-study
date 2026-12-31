"use client";

/**
 * Transport state for the visualizer player (docs/visualizers/01 §2).
 * Owns the indexed trace, playhead, status and speed. The clock lives
 * in use-playback-timer.ts; machines/renderers never touch timing.
 */
import { useCallback, useState } from "react";
import type { StepDraft, VizStep } from "./step.types";
import { usePlaybackTimer } from "./use-playback-timer";

export type PlayerStatus = "idle" | "playing" | "paused" | "ended";
export const SPEEDS = [0.25, 0.5, 1, 1.5, 2, 3] as const;

export interface VizPlayer<S> {
  steps: readonly VizStep<S>[];
  index: number;
  status: PlayerStatus;
  speed: number;
  current: VizStep<S> | null;
  isFirst: boolean;
  isLast: boolean;
  load: (drafts: readonly StepDraft<S>[], opts?: { autoplay?: boolean }) => void;
  append: (drafts: readonly StepDraft<S>[], opts?: { autoplay?: boolean }) => void;
  reset: () => void;
  play: () => void;
  pause: () => void;
  toggle: () => void;
  seek: (index: number) => void;
  next: () => void;
  prev: () => void;
  setSpeed: (speed: number) => void;
}

const withIndexes = <S,>(drafts: readonly StepDraft<S>[], offset: number): VizStep<S>[] =>
  drafts.map((d, i) => ({ ...d, index: offset + i }));

export function useVizPlayer<S>(): VizPlayer<S> {
  const [steps, setSteps] = useState<readonly VizStep<S>[]>([]);
  const [index, setIndex] = useState(0);
  const [status, setStatus] = useState<PlayerStatus>("idle");
  const [speed, setSpeedState] = useState<number>(1);

  const pauseIfPlaying = useCallback(() => {
    setStatus((s) => (s === "playing" || s === "ended" ? "paused" : s));
  }, []);

  const load = useCallback<VizPlayer<S>["load"]>((drafts, opts) => {
    setSteps(withIndexes(drafts, 0));
    setIndex(0);
    setStatus(drafts.length === 0 ? "idle" : opts?.autoplay === false ? "paused" : "playing");
  }, []);

  const append = useCallback<VizPlayer<S>["append"]>((drafts, opts) => {
    if (drafts.length === 0) return;
    const offset = steps.length;
    setSteps([...steps, ...withIndexes(drafts, offset)]);
    setIndex(offset);
    setStatus(opts?.autoplay === false ? "paused" : "playing");
  }, [steps]);

  const reset = useCallback(() => {
    setSteps([]);
    setIndex(0);
    setStatus("idle");
  }, []);

  const seek = useCallback((i: number) => {
    setIndex(Math.min(Math.max(i, 0), Math.max(steps.length - 1, 0)));
    pauseIfPlaying();
  }, [pauseIfPlaying, steps.length]);

  const play = useCallback(() => {
    if (steps.length === 0) return;
    if (status === "ended") setIndex(0);
    setStatus("playing");
  }, [steps.length, status]);

  const pause = useCallback(() => pauseIfPlaying(), [pauseIfPlaying]);
  const toggle = useCallback(() => (status === "playing" ? pause() : play()), [pause, play, status]);

  const next = useCallback(() => {
    pauseIfPlaying();
    setIndex((i) => Math.min(i + 1, Math.max(steps.length - 1, 0)));
  }, [pauseIfPlaying, steps.length]);

  const prev = useCallback(() => {
    pauseIfPlaying();
    setIndex((i) => Math.max(i - 1, 0));
  }, [pauseIfPlaying]);

  const setSpeed = useCallback((v: number) => {
    setSpeedState(SPEEDS.includes(v as (typeof SPEEDS)[number]) ? v : 1);
  }, []);

  usePlaybackTimer({
    status, steps, index, speed,
    onAdvance: () => setIndex((i) => Math.min(i + 1, steps.length - 1)),
    onEnd: () => setStatus("ended"),
  });

  return {
    steps, index, status, speed,
    current: steps[index] ?? null,
    isFirst: index <= 0,
    isLast: steps.length > 0 && index >= steps.length - 1,
    load, append, reset, play, pause, toggle, seek, next, prev, setSpeed,
  };
}
