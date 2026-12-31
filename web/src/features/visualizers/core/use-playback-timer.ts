"use client";

/** Playback clock: advances the playhead while status==="playing". */
import { useEffect, useRef } from "react";
import type { PlayerStatus } from "./use-viz-player";
import type { VizStep } from "./step.types";

const BASE_MS = 950;
const MIN_MS = 110;

interface PlaybackArgs<S> {
  status: PlayerStatus;
  steps: readonly VizStep<S>[];
  index: number;
  speed: number;
  onAdvance: () => void;
  onEnd: () => void;
}

export function usePlaybackTimer<S>({ status, steps, index, speed, onAdvance, onEnd }: PlaybackArgs<S>) {
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);

  useEffect(() => {
    if (status !== "playing" || steps.length === 0) return;
    const cur = steps[index];
    if (!cur) return;
    if (index >= steps.length - 1) {
      onEnd();
      return;
    }
    const ms = Math.max(MIN_MS, (BASE_MS * cur.weight) / speed);
    timer.current = setTimeout(onAdvance, ms);
    return () => {
      if (timer.current) clearTimeout(timer.current);
      timer.current = null;
    };
  }, [status, steps, index, speed, onAdvance, onEnd]);
}
