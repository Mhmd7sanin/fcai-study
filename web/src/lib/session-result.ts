import type { Question } from "./types";
import type { ExamSession, ResultAnswer, ResultRecord, SessionStatus } from "./records";
import { flushCurrent } from "./session";
import { activeMs } from "./session-clock";
import { createId } from "./seed";

/** Build the immutable result snapshot (questions + answers + timing). Pure. */
export function buildResult(
  s: ExamSession,
  questions: Question[],
  opts: { autoSubmitted?: boolean; now?: number } = {}
): ResultRecord {
  const now = opts.now ?? Date.now();
  const flushed = flushCurrent(s, now);
  const byId = new Map(questions.map((q) => [q.id, q]));
  const snapshot = flushed.questionIds
    .map((id) => byId.get(id))
    .filter((q): q is Question => Boolean(q));

  const answers: Record<string, ResultAnswer> = {};
  for (const q of snapshot) {
    const a = flushed.answers[q.id] ?? { selectedOptionIds: [], timeSpentMs: 0 };
    answers[q.id] = {
      questionId: q.id,
      selectedOptionIds: [...a.selectedOptionIds],
      essayText: a.essayText,
      selfAssessment: a.selfAssessment,
      timeSpentMs: Math.round(a.timeSpentMs),
      flagged: flushed.flagged[q.id] || undefined,
    };
  }

  const elapsed = activeMs({ ...flushed, completedAt: now }, now);
  const timed = flushed.mode === "simulation" && flushed.durationMinutes != null;
  const totalTimeMs = timed
    ? Math.min(elapsed, (flushed.durationMinutes as number) * 60_000)
    : elapsed;

  return {
    id: createId("res"),
    sessionId: flushed.id,
    subjectId: flushed.subjectId,
    examId: flushed.examId,
    origin: flushed.origin,
    mode: flushed.mode,
    title: flushed.title,
    examType: flushed.examType,
    startedAt: flushed.startedAt,
    completedAt: now,
    totalTimeMs: Math.round(totalTimeMs),
    pausedMs: Math.round(flushed.totalPausedMs),
    timed,
    durationMinutes: flushed.durationMinutes,
    autoSubmitted: opts.autoSubmitted || undefined,
    questions: snapshot,
    answers,
    seed: flushed.seed,
    templateId: flushed.templateId,
    bankVersion: flushed.bankVersion,
  };
}

/** Return the completed session (with result link) and the result snapshot. */
export function completeSession(
  s: ExamSession,
  questions: Question[],
  opts: { autoSubmitted?: boolean; now?: number } = {}
): { session: ExamSession; result: ResultRecord } {
  const now = opts.now ?? Date.now();
  const result = buildResult(s, questions, { ...opts, now });
  const session: ExamSession = {
    ...s,
    status: "completed" as SessionStatus,
    completedAt: result.completedAt,
    resultId: result.id,
    updatedAt: now,
    answers: Object.fromEntries(
      Object.entries(s.answers).map(([k, a]) => [k, { ...a, segmentStartedAt: undefined }])
    ),
  };
  return { session, result };
}
