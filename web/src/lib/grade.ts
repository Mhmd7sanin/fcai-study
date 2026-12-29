import type { Question } from "./types";

export type SelfAssessment = "correct" | "partial" | "incorrect";

export interface GradableAnswer {
  selectedOptionIds: string[];
  essayText?: string;
  selfAssessment?: SelfAssessment;
}

export type AnswerStatus =
  | "correct"
  | "partial"
  | "incorrect"
  | "unanswered"
  | "pending";

export function correctOptionIds(q: Question): string[] {
  if (q.type === "essay") return [];
  return q.correctOptionIds;
}

/** Exact set equality between the selected options and the correct options. */
export function objectiveCorrect(q: Question, selected: string[]): boolean {
  const correct = [...new Set(correctOptionIds(q))].sort();
  const chosen = [...new Set(selected)].sort();
  if (correct.length === 0) return false;
  return (
    correct.length === chosen.length &&
    correct.every((c, i) => c === chosen[i])
  );
}

export function statusFor(q: Question, ans: GradableAnswer): AnswerStatus {
  if (q.type === "essay") {
    if (ans.selfAssessment === "correct") return "correct";
    if (ans.selfAssessment === "partial") return "partial";
    if (ans.selfAssessment === "incorrect") return "incorrect";
    if ((ans.essayText ?? "").trim().length > 0) return "pending";
    return "unanswered";
  }
  if (ans.selectedOptionIds.length === 0) return "unanswered";
  return objectiveCorrect(q, ans.selectedOptionIds) ? "correct" : "incorrect";
}

/** Marks awarded for one answer. Essays with no self-assessment earn 0. */
export function marksObtained(q: Question, ans: GradableAnswer): number {
  if (q.type === "essay") {
    if (ans.selfAssessment === "correct") return q.marks;
    if (ans.selfAssessment === "partial")
      return Math.round(q.marks * 5) / 10;
    return 0;
  }
  return objectiveCorrect(q, ans.selectedOptionIds) ? q.marks : 0;
}

export interface Summary {
  total: number;
  correct: number;
  partial: number;
  incorrect: number;
  pending: number;
  unanswered: number;
  marksObtained: number;
  totalMarks: number;
  percent: number;
}

export function summarize(
  questions: Question[],
  answers: Record<string, GradableAnswer>
): Summary {
  const s: Summary = {
    total: questions.length,
    correct: 0,
    partial: 0,
    incorrect: 0,
    pending: 0,
    unanswered: 0,
    marksObtained: 0,
    totalMarks: 0,
    percent: 0,
  };
  for (const q of questions) {
    const ans = answers[q.id] ?? { selectedOptionIds: [] };
    const st = statusFor(q, ans);
    if (st === "correct") s.correct++;
    else if (st === "partial") s.partial++;
    else if (st === "incorrect") s.incorrect++;
    else if (st === "pending") s.pending++;
    else s.unanswered++;
    s.totalMarks += q.marks;
    s.marksObtained += marksObtained(q, ans);
  }
  s.marksObtained = Math.round(s.marksObtained * 100) / 100;
  s.totalMarks = Math.round(s.totalMarks * 100) / 100;
  s.percent = s.totalMarks
    ? Math.round((s.marksObtained / s.totalMarks) * 1000) / 10
    : 0;
  return s;
}

export interface TimingRow {
  questionId: string;
  index: number;
  ms: number;
}

export interface TimingStats {
  totalAnsweringMs: number;
  averageMs: number;
  fastest: TimingRow | null;
  slowest: TimingRow | null;
  rows: TimingRow[];
}

export function timingStats(
  questions: Question[],
  answers: Record<string, { timeSpentMs?: number }>
): TimingStats {
  const rows: TimingRow[] = questions.map((q, index) => ({
    questionId: q.id,
    index,
    ms: Math.max(0, answers[q.id]?.timeSpentMs ?? 0),
  }));
  const totalAnsweringMs = rows.reduce((sum, r) => sum + r.ms, 0);
  let fastest: TimingRow | null = null;
  let slowest: TimingRow | null = null;
  for (const r of rows) {
    if (!fastest || r.ms < fastest.ms) fastest = r;
    if (!slowest || r.ms > slowest.ms) slowest = r;
  }
  return {
    totalAnsweringMs,
    averageMs: rows.length ? Math.round(totalAnsweringMs / rows.length) : 0,
    fastest: rows.length ? fastest : null,
    slowest: rows.length ? slowest : null,
    rows,
  };
}
