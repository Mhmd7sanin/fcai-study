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
  return (
    <div className={className}>
      <ol className="grid grid-cols-6 gap-1.5 sm:grid-cols-8 lg:grid-cols-6">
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
                  "relative flex h-8 w-full items-center justify-center rounded-lg border font-mono text-xs tabular-nums transition-colors",
                  current ? "border-navy ring-2 ring-navy ring-offset-1 ring-offset-surface" : "border-rule",
                  answered
                    ? "bg-navy-wash font-semibold text-navy"
                    : "bg-surface text-muted-foreground hover:border-rule-strong hover:text-ink"
                )}
              >
                {i + 1}
                {isFlagged && (
                  <span
                    className="absolute right-0.5 top-0.5 h-1.5 w-1.5 rounded-full bg-gold"
                    aria-hidden="true"
                  />
                )}
              </button>
            </li>
          );
        })}
      </ol>
      <ul className="mt-3 flex flex-wrap gap-x-3 gap-y-1 text-[11px] text-muted-foreground">
        <li className="flex items-center gap-1.5">
          <span className="h-2.5 w-2.5 rounded-md bg-navy-wash ring-1 ring-rule" aria-hidden="true" />
          Answered
        </li>
        <li className="flex items-center gap-1.5">
          <span className="h-2.5 w-2.5 rounded-md bg-surface ring-1 ring-rule" aria-hidden="true" />
          Unanswered
        </li>
        <li className="flex items-center gap-1.5">
          <span className="h-2.5 w-2.5 rounded-full bg-gold" aria-hidden="true" />
          Flagged
        </li>
        <li className="flex items-center gap-1.5">
          <span className="h-2.5 w-2.5 rounded-md ring-2 ring-navy" aria-hidden="true" />
          Current
        </li>
      </ul>
    </div>
  );
}
