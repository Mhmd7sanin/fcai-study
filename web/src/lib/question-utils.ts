import type { Question, QuestionType } from "./types";
import type { SessionAnswer } from "./records";

export const TYPE_SHORT: Record<QuestionType, string> = {
  mcq: "MCQ",
  msq: "MSQ",
  true_false: "T/F",
  essay: "Written",
};

export const TYPE_LONG: Record<QuestionType, string> = {
  mcq: "Multiple choice",
  msq: "Select all that apply",
  true_false: "True / false",
  essay: "Written response",
};

const ORDER: QuestionType[] = ["mcq", "msq", "true_false", "essay"];

/** e.g. "14 MCQ · 3 MSQ · 3 T/F · 5 Written" */
export function typeBreakdown(questions: Question[]): string {
  return ORDER.map((t) => {
    const n = questions.filter((q) => q.type === t).length;
    return n > 0 ? `${n} ${TYPE_SHORT[t]}` : null;
  })
    .filter(Boolean)
    .join(" · ");
}

export function marksTotal(questions: Question[]): number {
  return Math.round(questions.reduce((s, q) => s + q.marks, 0) * 100) / 100;
}

export function compactText(text: string, max = 160): string {
  const flat = text.replace(/\s+/g, " ").trim();
  return flat.length > max ? `${flat.slice(0, max - 1).trimEnd()}…` : flat;
}

/** True when the student has put anything down for this question. */
export function isAnswered(
  question: Question | undefined,
  answer: SessionAnswer | undefined
): boolean {
  if (!answer) return false;
  if (question?.type === "essay") return (answer.essayText ?? "").trim().length > 0;
  return answer.selectedOptionIds.length > 0;
}
