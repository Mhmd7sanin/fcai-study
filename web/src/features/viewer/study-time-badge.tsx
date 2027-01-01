"use client";

import { useEffect, useState } from "react";
import { Timer } from "lucide-react";
import { formatStudyTime, loadStudySeconds } from "@/lib/study-time";

/**
 * "Studied 12:34" chip for a document card, shown only when this browser
 * has recorded study time for that PDF. Reads storage after mount (the
 * index is server-rendered) and refreshes on return/focus so time earned
 * in the viewer appears when the student comes back to the list.
 */
export function StudyTimeBadge({ studyKey }: { studyKey: string }) {
  const [seconds, setSeconds] = useState(0);

  useEffect(() => {
    const refresh = () => setSeconds(loadStudySeconds(studyKey));
    refresh();
    document.addEventListener("visibilitychange", refresh);
    window.addEventListener("focus", refresh);
    window.addEventListener("pageshow", refresh);
    return () => {
      document.removeEventListener("visibilitychange", refresh);
      window.removeEventListener("focus", refresh);
      window.removeEventListener("pageshow", refresh);
    };
  }, [studyKey]);

  if (seconds <= 0) return null;
  return (
    <span
      data-testid="study-time-badge"
      className="inline-flex items-center gap-1 text-xs font-medium text-navy"
      title="Total time you have spent studying this PDF on this device"
    >
      <Timer className="size-3.5" aria-hidden="true" />
      Studied {formatStudyTime(seconds)}
    </span>
  );
}
