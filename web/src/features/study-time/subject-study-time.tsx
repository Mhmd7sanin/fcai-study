"use client";

import { useEffect, useState } from "react";
import { cn } from "@/lib/utils";
import {
  formatStudyTime,
  loadStudySeconds,
  STUDY_TIME_UPDATE_EVENT,
  studyTimeStorageKey,
  subjectStudyTimeKey,
  type StudyTimeUpdate,
} from "@/lib/study-time";

export interface SubjectStudyTimeProps {
  subjectId: string;
  className?: string;
}

/**
 * Compact, hydration-safe subject total. Updates from the active timer are
 * delivered by a same-tab event; cross-tab changes use the storage event.
 */
export function SubjectStudyTime({ subjectId, className }: SubjectStudyTimeProps) {
  const [snapshot, setSnapshot] = useState<{ key: string; seconds: number } | null>(null);
  const key = subjectStudyTimeKey(subjectId);

  useEffect(() => {
    const refresh = () => setSnapshot({ key, seconds: loadStudySeconds(key) });
    const onSameTabUpdate = (event: Event) => {
      const { detail } = event as CustomEvent<StudyTimeUpdate>;
      if (detail?.key === null) {
        refresh();
      } else if (detail?.key === key && typeof detail.seconds === "number") {
        setSnapshot({ key, seconds: detail.seconds });
      }
    };
    const onStorage = (event: StorageEvent) => {
      if (event.key === null || event.key === studyTimeStorageKey(key)) refresh();
    };

    refresh();
    window.addEventListener(STUDY_TIME_UPDATE_EVENT, onSameTabUpdate);
    window.addEventListener("storage", onStorage);
    window.addEventListener("focus", refresh);
    window.addEventListener("pageshow", refresh);
    document.addEventListener("visibilitychange", refresh);

    return () => {
      window.removeEventListener(STUDY_TIME_UPDATE_EVENT, onSameTabUpdate);
      window.removeEventListener("storage", onStorage);
      window.removeEventListener("focus", refresh);
      window.removeEventListener("pageshow", refresh);
      document.removeEventListener("visibilitychange", refresh);
    };
  }, [key]);

  const seconds = snapshot?.key === key ? snapshot.seconds : 0;
  const formatted = formatStudyTime(seconds);
  return (
    <span
      data-testid="subject-study-time"
      aria-label={`Time in subject: ${formatted}`}
      className={cn("inline-flex tabular-nums text-xs text-muted-foreground", className)}
    >
      Time in subject · {formatted}
    </span>
  );
}
