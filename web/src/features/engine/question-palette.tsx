"use client";

import type { Question } from "@/lib/types";
import type { SessionAnswer } from "@/lib/records";
import { isAnswered } from "@/lib/question-utils";
import { cn } from "@/lib/utils";

export function QuestionPalette({
  questions,
  answers,
  currentIndex,
  flagged,
  onJump,
  className,
}: {
  questions: Question[];
  answers: Record<string, SessionAnswer>;
  currentIndex: number;
  flagged: Record<string, boolean>;
  onJump?: (index: number) => void;
  className?: string;
}) {
  const answeredCount = questions.filter((q) => isAnswered(q, answers[q.id])).length;
  const progress = questions.length ? Math.round((answeredCount / questions.length) * 100) : 0;

  return (
    <div className={className}>
      <div className="mb-3.5">
        <div className="mb-1.5 flex items-center justify-between">
          <span className="text-[10px] font-bold uppercase tracking-[0.14em] text-muted-foreground">
            Progress
          </span>
          <span className="font-mono text-[11px] font-bold text-navy">
            {answeredCount} / {questions.length}
          </span>
        </div>
        <div
          className="h-2 overflow-hidden rounded-full bg-muted ring-1 ring-rule"
          role="progressbar"
          aria-valuenow={answeredCount}
          aria-valuemin={0}
          aria-valuemax={questions.length}
          aria-label="Answered questions"
        >
          <div
            className="h-full rounded-full bg-navy transition-[width] duration-300 ease-out"
            style={{ width: `${progress}%`, minWidth: answeredCount > 0 ? 10 : 0 }}
          />
        </div>
      </div>

      <ol className="grid grid-cols-6 gap-2 sm:grid-cols-8 lg:grid-cols-6">
        {questions.map((q, i) => {
          const current = i === currentIndex;
          const answered = isAnswered(q, answers[q.id]);
          const isFlagged = Boolean(flagged[q.id]);
          const label = `Question ${i + 1}${answered ? ", answered" : ", unanswered"}${
            isFlagged ? ", flagged" : ""
          }${current ? ", current" : ""}`;
          return (
            <li key={q.id}>
              <button
                type="button"
                onClick={() => onJump?.(i)}
                aria-label={label}
                aria-current={current ? "true" : undefined}
                className={cn(
                  "relative flex h-9 w-full items-center justify-center rounded-xl border-2 font-mono text-[13px] font-bold tabular-nums transition-all duration-150",
                  "focus-visible:outline-none focus-visible:ring-[3px] focus-visible:ring-navy/40 focus-visible:ring-offset-1",
                  current && "z-10 scale-[1.08] shadow-md ring-[3px] ring-navy/25",
                  answered
                    ? "border-navy bg-navy text-white shadow-sm hover:-translate-y-0.5 hover:bg-navy/90"
                    : "border-rule-strong bg-surface text-ink-soft hover:-translate-y-0.5 hover:border-navy/60 hover:bg-navy-wash/50 hover:text-navy",
                  current && !answered && "border-navy text-navy"
                )}
              >
                {i + 1}
                {isFlagged && (
                  <span
                    className="absolute -right-1 -top-1 h-3 w-3 rounded-full border-2 border-card bg-gold shadow-sm"
                    aria-hidden="true"
                  />
                )}
              </button>
            </li>
          );
        })}
      </ol>

      <ul className="mt-4 grid grid-cols-2 gap-x-2 gap-y-2 rounded-xl border border-rule bg-paper/70 p-3 text-[11px] font-medium text-ink-soft">
        <li className="flex items-center gap-2">
          <span className="h-4 w-4 shrink-0 rounded-md bg-navy shadow-sm" aria-hidden="true" />
          Answered
        </li>
        <li className="flex items-center gap-2">
          <span className="h-4 w-4 shrink-0 rounded-md border-2 border-rule-strong bg-surface" aria-hidden="true" />
          Unanswered
        </li>
        <li className="flex items-center gap-2">
          <span className="h-4 w-4 shrink-0 rounded-md border-2 border-navy bg-surface ring-2 ring-navy/25" aria-hidden="true" />
          Current
        </li>
        <li className="flex items-center gap-2">
          <span className="relative h-4 w-4 shrink-0 rounded-md border-2 border-rule-strong bg-surface">
            <span className="absolute -right-1 -top-1 h-2 w-2 rounded-full border border-card bg-gold" aria-hidden="true" />
          </span>
          Flagged
        </li>
      </ul>
    </div>
  );
}
