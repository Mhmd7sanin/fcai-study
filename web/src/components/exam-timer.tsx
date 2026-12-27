"use client";

import { useEffect, useRef, useState, useCallback } from "react";

interface ExamTimerProps {
  deadlineAt: string | null;
  isPaused: boolean;
  totalPausedMs: number;
  onTimeExpired: () => void;
  onTick?: (remainingMs: number) => void;
}

export function ExamTimer({
  deadlineAt,
  isPaused,
  totalPausedMs,
  onTimeExpired,
  onTick,
}: ExamTimerProps) {
  const [remainingMs, setRemainingMs] = useState<number | null>(null);
  const intervalRef = useRef<number | null>(null);
  const lastTickRef = useRef<number>(0);

  const tick = useCallback(() => {
    if (!deadlineAt || isPaused) return;
    const now = Date.now();
    lastTickRef.current = now;

    const deadline = new Date(deadlineAt).getTime();
    let remaining = deadline - now - totalPausedMs;
    if (remaining < 0) remaining = 0;

    setRemainingMs(remaining);
    onTick?.(remaining);

    if (remaining <= 0) {
      onTimeExpired();
      if (intervalRef.current) {
        window.clearInterval(intervalRef.current);
        intervalRef.current = null;
      }
    }
  }, [deadlineAt, isPaused, totalPausedMs, onTimeExpired, onTick]);

  useEffect(() => {
    lastTickRef.current = Date.now();
    tick();
    intervalRef.current = window.setInterval(tick, 1000);
    return () => {
      if (intervalRef.current) window.clearInterval(intervalRef.current);
    };
  }, [tick, deadlineAt, isPaused, totalPausedMs]);

  const formatTime = (ms: number) => {
    const totalSeconds = Math.floor(ms / 1000);
    const minutes = Math.floor(totalSeconds / 60);
    const seconds = totalSeconds % 60;
    return minutes.toString().padStart(2, "0") + ":" + seconds.toString().padStart(2, "0");
  };

  return (
    <div className="flex items-center gap-3">
      {deadlineAt && (
        <div className="rounded-lg border border-border px-3 py-1.5 text-xs font-mono text-foreground">
          {remainingMs !== null ? formatTime(remainingMs) : "--:--"}
        </div>
      )}
    </div>
  );
}
