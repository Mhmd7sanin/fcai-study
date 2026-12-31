"use client";

import { Bookmark, CheckCircle2, Circle, Clock, XCircle } from "lucide-react";
import type { Question } from "@/lib/types";
import type { ResultAnswer } from "@/lib/records";
import type { AnswerStatus, SelfAssessment } from "@/lib/grade";
import { correctOptionIds, statusFor } from "@/lib/grade";
import { TYPE_LONG } from "@/lib/question-utils";
import { Badge } from "@/components/ui/badge";
import { Markdown } from "@/components/ui/markdown";
import { cn, formatClock } from "@/lib/utils";
import { Explanation } from "@/features/engine/option-list";
import { ReportIssueControl } from "@/components/report/report-issue-control";

const STATUS_LABEL: Record<AnswerStatus, string> = {
  correct: "Correct",
  partial: "Partial",
  incorrect: "Incorrect",
  unanswered: "Unanswered",
  pending: "Self-assess",
};

const STATUS_TONE: Record<AnswerStatus, "moss" | "gold" | "rust" | "neutral"> = {
  correct: "moss",
  partial: "gold",
  incorrect: "rust",
  unanswered: "neutral",
  pending: "gold",
};

const LETTERS = ["A", "B", "C", "D", "E", "F", "G", "H"];

const ESSAY_CHOICES: { value: SelfAssessment; label: string }[] = [
  { value: "correct", label: "Full marks" },
  { value: "partial", label: "Partially correct" },
  { value: "incorrect", label: "Incorrect" },
];

function sourceLine(q: Question): string {
  const s = q.source;
  const parts: string[] = [];
  if (s.type === "historical_exam") {
    parts.push(s.filename ? `Past exam · ${s.filename.replace(/\.[a-z0-9]+$/i, "")}` : "Past exam");
    if (s.examQuestion) parts.push(s.examQuestion);
    if (s.page) parts.push(`p. ${s.page}`);
  } else if (s.type === "textbook") {
    parts.push("Textbook");
    if (s.section) parts.push(s.section);
  } else if (s.type === "lecture") {
    parts.push("Lecture");
    if (s.lectureRef) parts.push(s.lectureRef);
  } else {
    if (s.section) parts.push(s.section);
    if (s.filename) parts.push(s.filename);
  }
  if (s.note) parts.push(s.note);
  return parts.join(" · ");
}

type ObjectiveQuestion = Exclude<Question, { type: "essay" }>;

function optionText(q: ObjectiveQuestion, id: string): string {
  const idx = q.options.findIndex((o) => o.id === id);
  const text = q.options[idx]?.text ?? id;
  if (q.type === "true_false") return text;
  return idx >= 0 ? `${LETTERS[idx] ?? id}. ${text}` : text;
}

export interface QuestionReviewProps {
  question: Question;
  answer: ResultAnswer | undefined;
  index: number;
  saved: boolean;
  onToggleSaved: () => void;
  onAssess: (value: SelfAssessment) => void;
}

export function QuestionReview({
  question,
  answer,
  index,
  saved,
  onToggleSaved,
  onAssess,
}: QuestionReviewProps) {
  const status = statusFor(question, answer ?? { selectedOptionIds: [] });
  const correct = correctOptionIds(question);
  const selected = answer?.selectedOptionIds ?? [];
  const flagged = Boolean(answer?.flagged);
  const time = answer?.timeSpentMs ?? 0;
  const source = sourceLine(question);

  return (
    <article
      id={`q-${question.id}`}
      className="scroll-mt-20 rounded-lg border border-border bg-card shadow-sm"
    >
      <div className="flex flex-wrap items-center gap-2 border-b border-rule px-4 py-3 sm:px-5">
        <span className="font-mono text-xs font-semibold text-ink">Q{index + 1}</span>
        <Badge tone="navy">{TYPE_LONG[question.type]}</Badge>
        <Badge tone={STATUS_TONE[status]}>{STATUS_LABEL[status]}</Badge>
        <Badge tone="outline">
          {question.marks} {question.marks === 1 ? "mark" : "marks"}
        </Badge>
        {flagged && <Badge tone="gold">Flagged</Badge>}
        <span className="ml-auto flex items-center gap-1.5 font-mono text-[11px] tabular-nums text-muted-foreground">
          <Clock className="h-3 w-3" aria-hidden="true" />
          {formatClock(time)}
        </span>
        <button
          type="button"
          onClick={onToggleSaved}
          aria-pressed={saved}
          aria-label={saved ? `Remove question ${index + 1} from saved questions` : `Save question ${index + 1}`}
          className={cn(
            "rounded-lg border p-1.5 transition-colors",
            saved
              ? "border-gold/40 bg-gold-wash text-gold"
              : "border-rule text-muted-foreground hover:border-rule-strong hover:text-ink"
          )}
        >
          <Bookmark className={cn("h-3.5 w-3.5", saved && "fill-current")} aria-hidden="true" />
        </button>
        <ReportIssueControl question={question} />
      </div>

      <div className="px-4 py-4 sm:px-5 sm:py-5">
        <Markdown text={question.questionText} className="text-[15.5px] !text-ink" />
        {question.context?.code && (
          <pre className="mt-3 overflow-x-auto rounded-lg bg-ink px-4 py-3 font-mono text-[12px] leading-relaxed text-[#f3efe4]">
            <code>{question.context.code}</code>
          </pre>
        )}

        {question.type !== "essay" ? (
          <div className="mt-4">
            <p className="text-xs text-muted-foreground">
              <span className="font-semibold uppercase tracking-[0.08em]">Your answer:</span>{" "}
              {selected.length === 0
                ? "Not answered"
                : selected.map((id) => optionText(question, id)).join(" · ")}
              {status === "incorrect" && (
                <>
                  {"  ·  "}
                  <span className="text-moss">
                    Correct: {correct.map((id) => optionText(question, id)).join(" · ")}
                  </span>
                </>
              )}
            </p>
            <ul className="mt-3 space-y-1.5">
              {question.options.map((opt, i) => {
                const isCorrect = correct.includes(opt.id);
                const isSelected = selected.includes(opt.id);
                const wrongPick = isSelected && !isCorrect;
                return (
                  <li
                    key={opt.id}
                    className={cn(
                      "flex items-start gap-2.5 rounded-lg border px-3 py-2 text-[14px] leading-relaxed",
                      isCorrect
                        ? "border-moss/50 bg-moss-wash text-ink"
                        : wrongPick
                          ? "border-rust/50 bg-rust-wash text-ink"
                          : "border-rule bg-surface text-ink-soft"
                    )}
                  >
                    {isCorrect ? (
                      <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-moss" aria-label="Correct option" />
                    ) : wrongPick ? (
                      <XCircle className="mt-0.5 h-4 w-4 shrink-0 text-rust" aria-label="Your answer — incorrect" />
                    ) : (
                      <Circle className="mt-0.5 h-4 w-4 shrink-0 text-rule-strong" aria-hidden="true" />
                    )}
                    <span className="min-w-0 flex-1">
                      {question.type !== "true_false" && (
                        <span className="mr-1.5 font-mono text-xs text-muted-foreground">
                          {LETTERS[i] ?? i + 1}
                        </span>
                      )}
                      {opt.text}
                      {isSelected && (
                        <span className="ml-2 text-[11px] font-medium uppercase tracking-wide text-navy">
                          your pick
                        </span>
                      )}
                    </span>
                  </li>
                );
              })}
            </ul>
            {question.type === "msq" && question.optionExplanations && (
              <ul className="mt-2 space-y-1 text-xs leading-relaxed text-ink-soft">
                {question.options
                  .filter((o) => question.optionExplanations[o.id] && (correct.includes(o.id) || selected.includes(o.id)))
                  .map((o) => (
                    <li key={o.id}>
                      <span className="font-medium text-ink">{optionText(question, o.id)}:</span>{" "}
                      {question.optionExplanations[o.id]}
                    </li>
                  ))}
              </ul>
            )}
            <div className="mt-4">
              <Explanation text={question.explanation} />
            </div>
          </div>
        ) : (
          <div className="mt-4 space-y-4">
            <div>
              <h3 className="text-xs font-semibold uppercase tracking-[0.1em] text-muted-foreground">
                Your answer
              </h3>
              {(answer?.essayText ?? "").trim() ? (
                <pre className="mt-1.5 whitespace-pre-wrap rounded-lg border border-rule bg-paper/60 px-4 py-3 font-mono text-[13px] leading-relaxed text-ink">
                  {answer?.essayText}
                </pre>
              ) : (
                <p className="mt-1.5 rounded-lg border border-dashed border-rule px-4 py-3 text-sm text-muted-foreground">
                  You left this answer blank.
                </p>
              )}
            </div>

            <section aria-label="Model answer" className="rounded-lg border border-rule bg-paper/40 p-4">
              <p className="eyebrow !text-[10px]">Model answer</p>
              <Markdown text={question.modelAnswer} className="mt-2" />
            </section>

            <section aria-label="Marking scheme">
              <h3 className="text-xs font-semibold uppercase tracking-[0.1em] text-muted-foreground">
                Marking scheme · {question.marks} marks
              </h3>
              <ol className="mt-2 divide-y divide-rule rounded-lg border border-rule">
                {question.markingScheme.map((row, i) => (
                  <li key={i} className="flex items-start justify-between gap-3 px-3.5 py-2 text-[13px] leading-relaxed">
                    <span className="text-ink-soft">{row.criterion}</span>
                    <span className="shrink-0 font-mono text-xs text-ink">{row.marks}</span>
                  </li>
                ))}
              </ol>
            </section>

            {question.commonMistakes.length > 0 && (
              <details className="rounded-lg border border-rule px-4 py-2.5">
                <summary className="cursor-pointer text-[13px] font-medium text-ink">
                  Common mistakes ({question.commonMistakes.length})
                </summary>
                <ul className="mt-2 list-disc space-y-1 pl-5 text-[13px] leading-relaxed text-ink-soft">
                  {question.commonMistakes.map((m, i) => (
                    <li key={i}>{m}</li>
                  ))}
                </ul>
              </details>
            )}

            <section
              aria-label="Self-assessment"
              className={cn(
                "rounded-lg border p-4",
                status === "pending" ? "border-gold/50 bg-gold-wash/50" : "border-rule bg-paper/40"
              )}
            >
              <h3 className="text-sm font-semibold text-ink">
                {status === "pending" ? "Self-assess this answer" : "Your self-assessment"}
              </h3>
              <p className="mt-0.5 text-xs leading-relaxed text-muted-foreground">
                {status === "pending"
                  ? "This written answer counts as 0 until you compare it with the scheme and mark yourself."
                  : "Change this if you re-read your answer and want to adjust the score."}
              </p>
              <div
                role="radiogroup"
                aria-label="Self-assessment"
                className="mt-3 flex flex-wrap gap-2"
              >
                {ESSAY_CHOICES.map((c) => {
                  const active = answer?.selfAssessment === c.value;
                  return (
                    <button
                      key={c.value}
                      type="button"
                      role="radio"
                      aria-checked={active}
                      onClick={() => onAssess(c.value)}
                      className={cn(
                        "rounded-lg border px-3 py-1.5 text-[13px] font-medium transition-colors",
                        active
                          ? c.value === "correct"
                            ? "border-moss bg-moss text-paper"
                            : c.value === "partial"
                              ? "border-gold bg-gold text-paper"
                              : "border-rust bg-rust text-paper"
                          : "border-rule-strong bg-surface text-ink-soft hover:border-ink/40"
                      )}
                    >
                      {c.label}
                    </button>
                  );
                })}
              </div>
            </section>
          </div>
        )}

        <p className="mt-4 border-t border-rule pt-3 text-[11px] leading-relaxed text-muted-foreground">
          {source || "Source not recorded"}
          {question.concepts.length > 0 && <> · Concepts: {question.concepts.join(", ")}</>}
        </p>
      </div>
    </article>
  );
}
