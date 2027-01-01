"use client";

import { Timer } from "lucide-react";
import { cn } from "@/lib/utils";
import { formatStudyTime } from "@/lib/study-time";
import { useStudyTimer } from "./use-study-timer";

/**
 * Study-time bar rendered ABOVE the PDF viewer (never overlaid on the
 * document). Counts only while this tab is visible and focused; pauses
 * when the student switches away and resumes from the saved total.
 */
export function StudyTimerBar({ studyKey, className }: { studyKey: string; className?: string }) {
  const { seconds, counting } = useStudyTimer(studyKey);
  const formatted = formatStudyTime(seconds);

  return (
    <div
      data-testid="study-timer-bar"
      className={cn(
        "flex flex-wrap items-center gap-x-3 gap-y-1 rounded-lg border border-border bg-card px-3 py-2 shadow-sm",
        className,
      )}
    >
      <span className="inline-flex items-center gap-2 text-[13px] font-medium text-foreground">
        <Timer className="size-4 shrink-0 text-navy" aria-hidden="true" />
        Study time on this PDF
      </span>
      <span
        role="timer"
        aria-label={`Study time on this document: ${formatted}`}
        className="font-mono text-sm font-semibold tabular-nums text-foreground"
      >
        {formatted}
      </span>
      <span
        className={cn(
          "inline-flex items-center gap-1.5 rounded-full px-2 py-0.5 text-[11px] font-semibold",
          counting ? "bg-moss-wash text-moss" : "bg-muted text-muted-foreground",
        )}
      >
        <span
          aria-hidden="true"
          className={cn("size-1.5 rounded-full", counting ? "bg-moss motion-safe:animate-pulse" : "bg-muted-foreground/60")}
        />
        {counting ? "Counting" : "Paused"}
      </span>
      <span className="w-full text-[11px] text-muted-foreground sm:w-auto sm:flex-1 sm:text-right">
        {counting
          ? "Counts only while this tab is open and focused."
          : "Paused — return to this tab and it resumes where you left off."}
      </span>
    </div>
  );
}
