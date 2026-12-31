"use client";

import { cn } from "@/lib/utils";
import type { VizStep } from "./step.types";

interface StepListProps<S> {
  steps: readonly VizStep<S>[];
  index: number;
  onSeek: (index: number) => void;
}

/** Clickable chapter list of every step title; current step is marked. */
export function StepList<S>({ steps, index, onSeek }: StepListProps<S>) {
  if (steps.length === 0) return null;
  return (
    <nav aria-label="Steps" className="rounded-lg border border-rule bg-surface p-3 shadow-sm">
      <p className="mb-2 text-[11px] font-bold tracking-[0.12em] text-muted-foreground uppercase">Steps</p>
      <ol className="max-h-64 space-y-0.5 overflow-y-auto pr-1">
        {steps.map((s, i) => (
          <li key={s.index}>
            <button
              type="button"
              onClick={() => onSeek(i)}
              aria-current={i === index ? "step" : undefined}
              className={cn(
                "flex w-full cursor-pointer items-baseline gap-2 rounded-md px-2 py-1 text-left text-[13px]",
                i === index
                  ? "bg-navy font-semibold text-white"
                  : "text-foreground hover:bg-muted",
              )}
            >
              <span className={cn("shrink-0 tabular-nums", i === index ? "text-white/80" : "text-muted-foreground")}>
                {i + 1}.
              </span>
              <span className="truncate">{s.narration.title}</span>
            </button>
          </li>
        ))}
      </ol>
    </nav>
  );
}
