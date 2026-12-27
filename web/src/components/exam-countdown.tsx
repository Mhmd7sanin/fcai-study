"use client";

import { useEffect, useState } from "react";
import { cn } from "@/lib/utils";

type ExamPhase = "before" | "during" | "after";

interface ExamCountdownProps {
  examDate?: string; // ISO, Africa/Cairo
  className?: string;
}

function getZonedTimeMs(config: {
  date: string;
  hour: number;
  minute: number;
  timeZone: string;
}): number {
  const [year, month, day] = config.date.split("-").map(Number);
  let ms = Date.UTC(year, month - 1, day, config.hour - 2, config.minute);
  const formatter = new Intl.DateTimeFormat("en-US", {
    timeZone: config.timeZone,
    year: "numeric",
    month: "numeric",
    day: "numeric",
    hour: "numeric",
    minute: "numeric",
    hour12: false,
  });
  for (let i = 0; i < 24; i++) {
    const parts = Object.fromEntries(
      formatter.formatToParts(new Date(ms)).map((part) => [part.type, part.value]),
    );
    const tzYear = Number(parts.year);
    const tzMonth = Number(parts.month);
    const tzDay = Number(parts.day);
    const tzHour = Number(parts.hour);
    const tzMinute = Number(parts.minute);
    if (
      tzYear === year &&
      tzMonth === month &&
      tzDay === day &&
      tzHour === config.hour &&
      tzMinute === config.minute
    ) {
      return ms;
    }
    ms +=
      (config.hour - tzHour) * 3_600_000 +
      (config.minute - tzMinute) * 60_000 +
      (day - tzDay) * 86_400_000;
  }
  return ms;
}

function pad(value: number): string {
  return String(value).padStart(2, "0");
}

function formatDurationParts(ms: number) {
  if (ms <= 0) {
    return { days: 0, hours: 0, minutes: 0, seconds: 0 };
  }
  const totalSeconds = Math.floor(ms / 1000);
  const days = Math.floor(totalSeconds / 86_400);
  const hours = Math.floor((totalSeconds % 86_400) / 3600);
  const minutes = Math.floor((totalSeconds % 3600) / 60);
  const seconds = totalSeconds % 60;
  return { days, hours, minutes, seconds };
}

export function ExamCountdown({
  examDate,
  className,
}: ExamCountdownProps) {
  const [phase, setPhase] = useState<ExamPhase | null>(null);
  const [remainingMs, setRemainingMs] = useState<number | null>(null);

  useEffect(() => {
    if (!examDate) {
      setPhase(null);
      setRemainingMs(null);
      return;
    }
    const [datePart, timePart] = examDate.split("T");
    const [hourStr, minuteStr] = timePart.split(":");
    const hour = Number(hourStr);
    const minute = Number(minuteStr);
    const timeZone = "Africa/Cairo";

    function tick() {
      const now = Date.now();
      const startMs = getZonedTimeMs({ date: datePart, hour, minute, timeZone });
      const endMs = startMs + 120 * 60 * 1000; // 2-hour exam window
      let nextPhase: ExamPhase;
      let rem: number | null;
      if (now < startMs) {
        nextPhase = "before";
        rem = startMs - now;
      } else if (now < endMs) {
        nextPhase = "during";
        rem = endMs - now;
      } else {
        nextPhase = "after";
        rem = 0;
      }
      setPhase(nextPhase);
      setRemainingMs(rem);
    }

    tick();
    const id = window.setInterval(tick, 1000);
    return () => window.clearInterval(id);
  }, [examDate]);

  const DURATION_UNITS = ["Days", "Hrs", "Min", "Sec"] as const;

  if (!examDate || phase === null) {
    return (
      <div
        className={cn(
          "mx-2 rounded-lg border border-border bg-muted/40 px-3 py-2.5",
          className,
        )}
        aria-hidden
      >
        <p className="text-[11px] font-medium uppercase tracking-wide text-muted-foreground/60">
          Exam in
        </p>
        <div className="flex items-center gap-1.5 text-xs font-semibold tabular-nums opacity-35">
          {DURATION_UNITS.map((unit) => (
            <span key={unit} className="min-w-[2.25rem]">
              --
            </span>
          ))}
        </div>
      </div>
    );
  }

  const phaseStyles: Record<
    ExamPhase,
    { container: string; label: string; timer: string; subtitle: string }
  > = {
    before: {
      container: "border-border bg-accent/40",
      label: "text-muted-foreground/60",
      timer: "text-foreground",
      subtitle: "text-muted-foreground/50",
    },
    during: {
      container: "border-amber-500/45 bg-amber-500/15",
      label: "text-amber-800/80 dark:text-amber-200/80",
      timer: "text-amber-950 dark:text-amber-50",
      subtitle: "text-amber-800/70 dark:text-amber-200/70",
    },
    after: {
      container: "border-emerald-500/45 bg-emerald-500/15",
      label: "text-emerald-800/80 dark:text-emerald-200/80",
      timer: "text-emerald-950 dark:text-emerald-50",
      subtitle: "text-emerald-800/70 dark:text-emerald-200/70",
    },
  };

  const styles = phaseStyles[phase];
  const parts = formatDurationParts(remainingMs ?? 0);
  const values = [parts.days, parts.hours, parts.minutes, parts.seconds];

  if (phase === "after") {
    return (
      <div
        className={cn(
          "mx-2 rounded-lg border px-3 py-2.5",
          styles.container,
          className,
        )}
        aria-live="polite"
      >
        <p className="text-sm font-semibold {styles.timer}">Exam finished ✅</p>
        <p className="mt-1 text-[11px] leading-snug {styles.subtitle}">
          Hope you did well!
        </p>
      </div>
    );
  }

  const label = phase === "before" ? "Exam in" : "Exam ongoing";
  const [, timePart] = examDate.split("T");
  const [hourStr, minuteStr] = timePart.split(":");
  const startHour = Number(hourStr);
  const startMinute = Number(minuteStr);
  const endHour = (startHour + 2) % 24;

  const subtitle =
    phase === "before"
      ? "Starts · Jan 15, 2027 · 10:00 Cairo"
      : `Ongoing · ends ${pad(endHour)}:${pad(startMinute)} Cairo`;

  return (
    <div
      className={cn(
        "mx-2 rounded-lg border px-3 py-2.5",
        styles.container,
        className,
      )}
      aria-live="polite"
      aria-atomic="true"
    >
      <div className="flex items-center justify-between gap-2">
        <span className={cn(
          "text-[11px] font-medium uppercase tracking-wide",
          styles.label,
        )}>
          {label}
        </span>
        <span className="text-[10px] {styles.subtitle}">{subtitle}</span>
      </div>
      <div className="mt-1">
        <div className="flex items-center gap-2 text-[10px] font-medium uppercase tracking-wide {styles.label}">
          {DURATION_UNITS.map((unit) => (
            <span key={unit} className="min-w-[2.25rem]">
              {unit}
            </span>
          ))}
        </div>
        <div className="flex items-center gap-1 text-xl font-semibold tabular-nums tracking-tight {styles.timer}">
          {values.map((value, index) => (
            <span key={DURATION_UNITS[index]} className="flex items-center gap-0.5">
              {index > 0 && (
                <span className="text-base font-normal opacity-50">:</span>
              )}
              <span className="min-w-[2.25rem]">{pad(value)}</span>
            </span>
          ))}
        </div>
        <span className="sr-only">
          {parts.days} days, {parts.hours} hours, {parts.minutes} minutes, {parts.seconds} seconds
        </span>
      </div>
    </div>
  );
}
