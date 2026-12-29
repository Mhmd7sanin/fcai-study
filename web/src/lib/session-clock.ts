import type { ExamSession } from "./records";
import { currentQuestionId, flushCurrent, startCurrentSegment } from "./session";

/** Elapsed active wall-clock time (pauses excluded). */
export function activeMs(s: ExamSession, now: number): number {
  const end = s.completedAt ?? now;
  const runningPause = s.pausedAt != null ? Math.max(0, now - s.pausedAt) : 0;
  return Math.max(0, end - s.startedAt - s.totalPausedMs - runningPause);
}

/** Remaining countdown for timed simulations (frozen while paused). Returns null when untimed. */
export function remainingMs(s: ExamSession, now: number): number | null {
  if (s.deadlineAt == null) return null;
  if (s.status === "completed") return 0;
  const anchor = s.pausedAt ?? now;
  return Math.max(0, s.deadlineAt - anchor);
}

export function isExpired(s: ExamSession, now: number): boolean {
  if (s.mode !== "simulation" || s.deadlineAt == null || s.status === "completed") return false;
  if (s.pausedAt != null) return false; // paused sessions freeze the deadline
  return now >= s.deadlineAt;
}

export function pauseSession(s: ExamSession, now: number): ExamSession {
  if (s.status !== "active") return s;
  const flushed = flushCurrent(s, now);
  return { ...flushed, status: "paused", pausedAt: now, updatedAt: now };
}

/** Resume a paused session: the pause duration is added back to the deadline. */
export function resumeSession(s: ExamSession, now: number): ExamSession {
  if (s.status !== "paused" || s.pausedAt == null) return s;
  const pausedFor = Math.max(0, now - s.pausedAt);
  const resumed: ExamSession = {
    ...s,
    status: "active",
    pausedAt: undefined,
    totalPausedMs: s.totalPausedMs + pausedFor,
    deadlineAt: s.deadlineAt != null ? s.deadlineAt + pausedFor : undefined,
    updatedAt: now,
  };
  return startCurrentSegment(resumed, now);
}

/**
 * Called once when a session is re-opened from storage: the time the tab was
 * closed is not counted, so the current question's timing segment restarts now.
 */
export function rehydrateSession(s: ExamSession, now: number): ExamSession {
  if (s.status !== "active") return s;
  const qid = currentQuestionId(s);
  if (!qid) return s;
  const prev = s.answers[qid];
  if (!prev) return s;
  return {
    ...s,
    answers: { ...s.answers, [qid]: { ...prev, segmentStartedAt: now } },
  };
}
