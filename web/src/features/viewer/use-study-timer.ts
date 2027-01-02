"use client";

/**
 * Counts focused, visible time on one PDF and aggregates it across visits.
 *
 * Counting runs only while the document is visible. It pauses instantly
 * on tab switch / app switch / minimize / screen lock
 * (`visibilitychange` + `pagehide`/`freeze`) and on window blur (another
 * app on top), and resumes on return (`focus`/`pageshow`/`resume`) from
 * the persisted total. (Visibility, not `document.hasFocus()`, is the
 * gate: background tabs are always `hidden`, and hasFocus() is unreliable
 * on some mobile/restore paths.) The 1 s interval exists only while
 * counting, the display state
 * lives in this small component (never re-renders the PDF viewer), and
 * storage writes are throttled (every 15 s + on every pause/unload).
 * Cross-tab safe: each flush re-reads storage and never lowers the total.
 */
import { useEffect, useRef, useState } from "react";
import {
  loadStudySeconds,
  publishStudyTimeUpdate,
  saveStudySeconds,
  STUDY_TIME_UPDATE_EVENT,
  type StudyTimeUpdate,
} from "@/lib/study-time";

export type StudyTimerStatus = "counting" | "paused";

const FLUSH_EVERY_SEC = 15;

export interface StudyTimer {
  seconds: number;
  counting: boolean;
  status: StudyTimerStatus;
}

export function useStudyTimer(key: string | null): StudyTimer {
  // Always start at 0 so SSR and the first client render agree; the effect
  // below loads the persisted total immediately after mount (no hydration
  // mismatch from differing server/client storage values).
  const [seconds, setSeconds] = useState<number>(0);
  const [status, setStatus] = useState<StudyTimerStatus>("paused");
  const baseRef = useRef<number>(0);
  const secondsRef = useRef<number>(0);

  useEffect(() => {
    if (!key) return;

    baseRef.current = loadStudySeconds(key);
    secondsRef.current = baseRef.current;
    setSeconds(baseRef.current);

    let segmentStart: number | null = null;
    let timer: ReturnType<typeof setInterval> | null = null;
    let lastFlushed = baseRef.current;

    const nowTotal = () =>
      baseRef.current + (segmentStart === null ? 0 : Math.floor((Date.now() - segmentStart) / 1000));

    const flush = (total: number): number => {
      // Another tab may have recorded more meanwhile — never go backwards.
      const merged = Math.max(total, loadStudySeconds(key));
      if (merged > total && segmentStart !== null) baseRef.current += merged - total;
      saveStudySeconds(key, merged);
      lastFlushed = merged;
      return merged;
    };

    const tick = () => {
      const total = nowTotal();
      if (total !== secondsRef.current) {
        secondsRef.current = total;
        setSeconds(total);
        publishStudyTimeUpdate({ key, seconds: total });
      }
      if (total - lastFlushed >= FLUSH_EVERY_SEC) flush(total);
    };

    const start = () => {
      if (segmentStart !== null) return;
      const stored = loadStudySeconds(key);
      if (stored > baseRef.current) baseRef.current = stored;
      segmentStart = Date.now();
      setStatus("counting");
      tick();
      timer = setInterval(tick, 1000);
    };

    const pause = () => {
      if (segmentStart === null) return;
      const total = nowTotal();
      baseRef.current = total;
      segmentStart = null;
      if (timer) clearInterval(timer);
      timer = null;
      const merged = flush(total);
      baseRef.current = merged;
      secondsRef.current = merged;
      setSeconds(merged);
      setStatus("paused");
    };

    const resumeIfBack = () => {
      if (document.visibilityState === "visible") start();
      else pause();
    };

    const onVisibility = () => {
      if (document.visibilityState === "hidden") pause();
      else resumeIfBack();
    };
    const onStudyTimeUpdate = (event: Event) => {
      const { detail } = event as CustomEvent<StudyTimeUpdate>;
      if (detail?.key !== null) return;

      // Erase-all may be invoked while this timer is mounted. Start the
      // still-active segment from zero so the next tick cannot restore the
      // erased total.
      baseRef.current = 0;
      secondsRef.current = 0;
      lastFlushed = 0;
      if (segmentStart !== null) segmentStart = Date.now();
      setSeconds(0);
    };

    const events: [Window | Document, string, () => void][] = [
      [document, "visibilitychange", onVisibility],
      [window, "blur", pause],
      [window, "focus", resumeIfBack],
      [window, "pagehide", pause],
      [window, "pageshow", resumeIfBack],
    ];
    // Page Lifecycle (Chromium/Android): freezing behaves like hiding.
    (document as Document).addEventListener("freeze", pause);
    (document as Document).addEventListener("resume", resumeIfBack);
    window.addEventListener(STUDY_TIME_UPDATE_EVENT, onStudyTimeUpdate);
    events.forEach(([t, type, fn]) => t.addEventListener(type, fn));

    resumeIfBack();

    return () => {
      pause();
      (document as Document).removeEventListener("freeze", pause);
      (document as Document).removeEventListener("resume", resumeIfBack);
      window.removeEventListener(STUDY_TIME_UPDATE_EVENT, onStudyTimeUpdate);
      events.forEach(([t, type, fn]) => t.removeEventListener(type, fn));
    };
  }, [key]);

  return { seconds, counting: status === "counting", status };
}
