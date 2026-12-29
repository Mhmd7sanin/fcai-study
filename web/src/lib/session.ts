import type { Question } from "./types";
import type { ExamKind, ExamSession, SessionAnswer, SessionMode, SessionOrigin } from "./records";
import { createId } from "./seed";

export interface CreateSessionInput {
  subjectId: string;
  subjectName: string;
  examId?: string;
  origin: SessionOrigin;
  mode: SessionMode;
  examType: ExamKind;
  title: string;
  instructions?: string;
  questionIds: string[];
  durationMinutes?: number;
  seed?: number;
  templateId?: string;
  bankVersion?: number;
  scope?: string;
  now?: number;
}

const blank = (): SessionAnswer => ({ selectedOptionIds: [], timeSpentMs: 0 });

export function createSession(input: CreateSessionInput): ExamSession {
  const now = input.now ?? Date.now();
  const answers: Record<string, SessionAnswer> = {};
  input.questionIds.forEach((qid, i) => {
    const a = blank();
    if (i === 0) a.segmentStartedAt = now;
    answers[qid] = a;
  });
  const timed = input.mode === "simulation" && typeof input.durationMinutes === "number";
  return {
    id: createId("ses"),
    subjectId: input.subjectId,
    subjectName: input.subjectName,
    examId: input.examId,
    origin: input.origin,
    mode: input.mode,
    examType: input.examType,
    title: input.title,
    instructions: input.instructions,
    questionIds: [...input.questionIds],
    answers,
    currentIndex: 0,
    flagged: {},
    status: "active",
    startedAt: now,
    updatedAt: now,
    durationMinutes: timed ? input.durationMinutes : undefined,
    deadlineAt: timed ? now + (input.durationMinutes as number) * 60_000 : undefined,
    totalPausedMs: 0,
    seed: input.seed,
    templateId: input.templateId,
    bankVersion: input.bankVersion,
    scope: input.scope,
  };
}

export function currentQuestionId(s: ExamSession): string | undefined {
  return s.questionIds[s.currentIndex];
}

function withAnswer(
  s: ExamSession,
  qid: string,
  patch: (a: SessionAnswer) => SessionAnswer
): ExamSession {
  const prev = s.answers[qid] ?? blank();
  return { ...s, answers: { ...s.answers, [qid]: patch(prev) } };
}

/** Commit the open timing segment of the current question up to `now`. */
export function flushCurrent(s: ExamSession, now: number): ExamSession {
  const qid = currentQuestionId(s);
  if (!qid) return s;
  const prev = s.answers[qid];
  if (!prev || prev.segmentStartedAt == null) return s;
  let end = now;
  if (s.deadlineAt != null) end = Math.min(end, s.deadlineAt);
  const delta = Math.max(0, end - prev.segmentStartedAt);
  return withAnswer(s, qid, (a) => ({
    ...a,
    timeSpentMs: a.timeSpentMs + delta,
    segmentStartedAt: undefined,
  }));
}

export function startCurrentSegment(s: ExamSession, now: number): ExamSession {
  if (s.status !== "active") return s;
  const qid = currentQuestionId(s);
  if (!qid) return s;
  return withAnswer(s, qid, (a) => ({ ...a, segmentStartedAt: now }));
}

export function goToQuestion(s: ExamSession, index: number, now: number): ExamSession {
  if (index < 0 || index >= s.questionIds.length || index === s.currentIndex) return s;
  if (s.status === "completed") return s;
  const flushed = flushCurrent(s, now);
  return startCurrentSegment({ ...flushed, currentIndex: index }, now);
}

/** Select an option (single choice) or toggle it (select-all). Locked once checked. */
export function selectOption(
  s: ExamSession,
  question: Question,
  optionId: string,
  now: number
): ExamSession {
  if (question.type === "essay") return s;
  const qid = question.id;
  const ans = s.answers[qid] ?? blank();
  if (ans.checked) return s;
  let nextIds: string[];
  if (question.type === "msq") {
    nextIds = ans.selectedOptionIds.includes(optionId)
      ? ans.selectedOptionIds.filter((id) => id !== optionId)
      : [...ans.selectedOptionIds, optionId];
  } else {
    nextIds = [optionId];
  }
  return withAnswer({ ...s, updatedAt: now }, qid, (a) => ({
    ...a,
    selectedOptionIds: nextIds,
  }));
}

export function markChecked(s: ExamSession, qid: string, now: number): ExamSession {
  return withAnswer({ ...s, updatedAt: now }, qid, (a) => ({ ...a, checked: true }));
}

export function setEssayText(s: ExamSession, qid: string, text: string, now: number): ExamSession {
  return withAnswer({ ...s, updatedAt: now }, qid, (a) => ({ ...a, essayText: text }));
}

export function revealEssay(s: ExamSession, qid: string, now: number): ExamSession {
  return withAnswer({ ...s, updatedAt: now }, qid, (a) => ({ ...a, revealed: true }));
}

export function setSelfAssessment(
  s: ExamSession,
  qid: string,
  value: NonNullable<SessionAnswer["selfAssessment"]>,
  now: number
): ExamSession {
  return withAnswer({ ...s, updatedAt: now }, qid, (a) => ({
    ...a,
    revealed: true,
    checked: true,
    selfAssessment: value,
  }));
}

export function toggleFlag(s: ExamSession, qid: string): ExamSession {
  return { ...s, flagged: { ...s.flagged, [qid]: !s.flagged[qid] } };
}
