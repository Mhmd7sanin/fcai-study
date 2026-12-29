"use client";

import type { ExamSchedule } from "@/lib/types";
import { useNow } from "@/lib/hooks";
import { cn, formatCountdown, formatExamDate } from "@/lib/utils";

export function ExamMoment({
  schedule,
  now,
  compact,
}: {
  schedule: ExamSchedule;
  now: number | null;
  compact?: boolean;
}) {
  if (!schedule.examDate) {
    return <p className="mt-1.5 text-xs text-muted-foreground">Date not announced yet</p>;
  }
  const start = Date.parse(schedule.examDate);
  const end = schedule.examEnd ? Date.parse(schedule.examEnd) : start + 3 * 3600_000;
  if (now == null) {
    return (
      <p
        className={cn(
          "mt-1.5 font-mono tabular-nums text-muted-foreground",
          compact ? "text-sm" : "text-xl leading-none"
        )}
        aria-hidden="true"
      >
        --:--:--
      </p>
    );
  }
  if (now < start) {
    return (
      <div className="mt-1.5">
        <p
          role="timer"
          aria-label={`${formatCountdown(start - now)} until the exam`}
          className={cn(
            "font-mono font-medium tabular-nums text-foreground",
            compact ? "text-sm" : "text-xl leading-none"
          )}
        >
          {formatCountdown(start - now)}
        </p>
        {!compact && (
          <p className="mt-1.5 text-[11px] uppercase tracking-[0.12em] text-muted-foreground">
            until the exam · Cairo time
          </p>
        )}
      </div>
    );
  }
  if (now <= end) {
    return (
      <p className="mt-1.5 flex items-center gap-2 text-sm font-medium text-rust">
        <span
          className="h-2 w-2 rounded-full bg-rust motion-safe:animate-pulse"
          aria-hidden="true"
        />
        Exam in progress
      </p>
    );
  }
  return <p className="mt-1.5 text-sm font-medium text-muted-foreground">Exam finished</p>;
}

/** Exam schedule + live countdown for the sidebar / workspace panels. */
export function CountdownPanel({
  schedule,
  className,
}: {
  schedule: ExamSchedule;
  className?: string;
}) {
  const now = useNow(1000);
  return (
    <div
      className={cn(
        "rounded-xl bg-card px-4 py-3.5 text-card-foreground shadow-sm ring-1 ring-foreground/10",
        className
      )}
    >
      <p className="eyebrow !text-[10px]">{schedule.label}</p>
      <p className="mt-1 text-[13px] font-medium text-ink">
        {formatExamDate(schedule.examDate, schedule.timezone)}
      </p>
      <ExamMoment schedule={schedule} now={now} />
    </div>
  );
}

export function CountdownChip({ schedule }: { schedule: ExamSchedule }) {
  const now = useNow(1000);
  return (
    <div className="text-right leading-tight">
      <p className="text-[10px] font-semibold uppercase tracking-[0.12em] text-muted-foreground">
        {(schedule.label.split("·")[0] ?? "Exam").trim()}
      </p>
      <ExamMoment schedule={schedule} now={now} compact />
    </div>
  );
}
