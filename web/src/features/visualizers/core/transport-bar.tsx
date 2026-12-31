"use client";

import { ChevronLeft, ChevronRight, Pause, Play, RotateCcw, SkipBack, SkipForward } from "lucide-react";
import { Button } from "@/components/ui/button";
import { SPEEDS, type VizPlayer } from "./use-viz-player";

interface TransportBarProps<S> {
  player: VizPlayer<S>;
  stepLabel: string;
}

/** Playback transport: restart / play-pause / step / scrubber / speed. */
export function TransportBar<S>({ player, stepLabel }: TransportBarProps<S>) {
  const { status, steps, index, speed } = player;
  const hasSteps = steps.length > 0;
  const pct = hasSteps && steps.length > 1 ? (index / (steps.length - 1)) * 100 : 0;

  return (
    <div className="flex flex-wrap items-center gap-x-3 gap-y-2" aria-label="Playback controls">
      <div className="flex items-center gap-1">
        <Button variant="ghost" size="icon" disabled={!hasSteps || player.isFirst}
          onClick={() => player.seek(0)} aria-label="Jump to first step" title="First step">
          <SkipBack />
        </Button>
        <Button variant="ghost" size="icon" disabled={!hasSteps || player.isFirst}
          onClick={player.prev} aria-label="Previous step" title="Previous step (←)">
          <ChevronLeft />
        </Button>
        <Button variant="primary" size="icon" disabled={!hasSteps}
          onClick={player.toggle}
          aria-label={status === "playing" ? "Pause" : status === "ended" ? "Replay from start" : "Play"}
          title={status === "playing" ? "Pause (Space)" : "Play (Space)"}>
          {status === "playing" ? <Pause /> : status === "ended" ? <RotateCcw /> : <Play />}
        </Button>
        <Button variant="ghost" size="icon" disabled={!hasSteps || player.isLast}
          onClick={player.next} aria-label="Next step" title="Next step (→)">
          <ChevronRight />
        </Button>
        <Button variant="ghost" size="icon" disabled={!hasSteps || player.isLast}
          onClick={() => player.seek(steps.length - 1)} aria-label="Jump to last step" title="Last step">
          <SkipForward />
        </Button>
      </div>

      <input
        type="range"
        min={0}
        max={Math.max(steps.length - 1, 0)}
        step={1}
        value={index}
        disabled={!hasSteps}
        onChange={(e) => player.seek(Number(e.target.value))}
        aria-label={stepLabel}
        aria-valuetext={player.current ? `Step ${index + 1} of ${steps.length}: ${player.current.narration.title}` : "No steps yet"}
        className="min-w-36 flex-1 accent-navy"
        style={{ background: `linear-gradient(to right, var(--color-navy) ${pct}%, var(--color-rule) ${pct}%)` }}
      />
      <span className="text-xs whitespace-nowrap text-muted-foreground tabular-nums" aria-hidden="true">
        {hasSteps ? `${index + 1} / ${steps.length}` : "—"}
      </span>

      <label className="flex items-center gap-1.5 text-xs text-muted-foreground">
        <span className="sr-only">Playback speed</span>
        <select
          value={speed}
          onChange={(e) => player.setSpeed(Number(e.target.value))}
          className="rounded-md border border-rule bg-surface px-1.5 py-1 text-xs text-foreground"
          aria-label="Playback speed"
        >
          {SPEEDS.map((s) => (
            <option key={s} value={s}>{s}×</option>
          ))}
        </select>
      </label>
    </div>
  );
}
