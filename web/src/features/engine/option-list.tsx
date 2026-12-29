"use client";

import type { ReactNode } from "react";
import { Check, CheckCircle2, Lightbulb, X, XCircle } from "lucide-react";
import type { McqQuestion, MsqQuestion, TrueFalseQuestion } from "@/lib/types";
import type { SessionAnswer } from "@/lib/records";
import { correctOptionIds, objectiveCorrect } from "@/lib/grade";
import { Button } from "@/components/ui/button";
import { Markdown } from "@/components/ui/markdown";
import { cn } from "@/lib/utils";

export type ObjectiveQuestion = McqQuestion | MsqQuestion | TrueFalseQuestion;

const LETTERS = ["A", "B", "C", "D", "E", "F", "G", "H"];

/** Inline formatting for option text (backticks become code). */
function inline(text: string): ReactNode[] {
  return text.split(/(`[^`]+`)/g).map((part, i) =>
    part.length > 2 && part.startsWith("`") && part.endsWith("`") ? (
      <code
        key={i}
        className="rounded-md bg-[#ece6d8] px-1 py-0.5 font-mono text-[0.86em] text-ink"
      >
        {part.slice(1, -1)}
      </code>
    ) : (
      <span key={i}>{part}</span>
    )
  );
}

function optionLabel(q: ObjectiveQuestion, id: string): string {
  const idx = q.options.findIndex((o) => o.id === id);
  const text = q.options[idx]?.text ?? id;
  if (q.type === "true_false") return text;
  return idx >= 0 ? (LETTERS[idx] ?? text) : text;
}

export function OptionList({
  question,
  answer,
  practice,
  onSelectOption,
  onCheck,
}: {
  question: ObjectiveQuestion;
  answer: SessionAnswer;
  practice: boolean;
  onSelectOption?: (optionId: string) => void;
  onCheck?: () => void;
}) {
  const isMsq = question.type === "msq";
  const correct = correctOptionIds(question);
  const selected = answer.selectedOptionIds;
  const checked = practice && Boolean(answer.checked);
  const locked = checked || !onSelectOption;
  const status = checked
    ? objectiveCorrect(question, selected)
      ? "correct"
      : "incorrect"
    : null;

  return (
    <div className="mt-5">
      <div
        role={isMsq ? "group" : "radiogroup"}
        aria-label={isMsq ? "Answer options — select all that apply" : "Answer options"}
        className="space-y-2"
      >
        {question.options.map((opt, i) => {
          const isSelected = selected.includes(opt.id);
          const showCorrect = checked && correct.includes(opt.id);
          const showWrong = checked && isSelected && !correct.includes(opt.id);
          const letter = question.type === "true_false" ? undefined : LETTERS[i] ?? String(i + 1);
          return (
            <button
              key={opt.id}
              type="button"
              role={isMsq ? "checkbox" : "radio"}
              aria-checked={isSelected}
              disabled={locked}
              onClick={() => onSelectOption?.(opt.id)}
              className={cn(
                "flex w-full items-start gap-3 rounded-lg border px-4 py-3 text-left text-[15px] leading-relaxed transition-colors",
                locked ? "cursor-default" : "cursor-pointer",
                showCorrect
                  ? "border-moss/60 bg-moss-wash text-ink"
                  : showWrong
                    ? "border-rust/60 bg-rust-wash text-ink"
                    : isSelected
                      ? "border-navy bg-navy-wash/70 text-ink"
                      : "border-rule bg-paper/40 text-ink hover:border-rule-strong hover:bg-paper",
                checked && !showCorrect && !showWrong && "opacity-60"
              )}
            >
              <span
                aria-hidden="true"
                className={cn(
                  "mt-0.5 flex h-5 w-5 shrink-0 items-center justify-center border text-[11px] font-semibold",
                  isMsq ? "rounded-lg" : "rounded-full",
                  showCorrect
                    ? "border-moss bg-moss text-paper"
                    : showWrong
                      ? "border-rust bg-rust text-paper"
                      : isSelected
                        ? "border-navy bg-navy text-paper"
                        : "border-rule-strong bg-surface text-ink-soft"
                )}
              >
                {showCorrect ? (
                  <Check className="h-3 w-3" />
                ) : showWrong ? (
                  <X className="h-3 w-3" />
                ) : isMsq ? (
                  isSelected ? (
                    <Check className="h-3 w-3" />
                  ) : null
                ) : isSelected ? (
                  letter ? (
                    letter
                  ) : (
                    <span className="h-2 w-2 rounded-full bg-paper" />
                  )
                ) : letter ? (
                  letter
                ) : null}
              </span>
              <span className="min-w-0 flex-1">
                <span className="block">{inline(opt.text)}</span>
                {question.type === "msq" &&
                  checked &&
                  question.optionExplanations[opt.id] && (
                    <span className="mt-1 block text-xs leading-relaxed text-ink-soft">
                      {question.optionExplanations[opt.id]}
                    </span>
                  )}
              </span>
            </button>
          );
        })}
      </div>

      {!practice && (
        <p className="mt-3 text-xs text-muted-foreground">
          {isMsq
            ? "Select every option that applies. Answers are saved as you go."
            : "Pick one option. Answers are saved as you go."}
        </p>
      )}

      {practice && !checked && (
        <div className="mt-4 flex flex-wrap items-center gap-3">
          <Button onClick={onCheck} disabled={selected.length === 0}>
            Check answer
          </Button>
          <p className="text-xs leading-relaxed text-muted-foreground">
            {isMsq
              ? "Select every option that applies, then check. You can change your selection before checking."
              : "Pick one option, then check. You can change it until you check."}
          </p>
        </div>
      )}

      {checked && status && (
        <div className="mt-4 space-y-3" role="status">
          <div
            className={cn(
              "flex items-start gap-2.5 rounded-lg border px-4 py-3 text-sm",
              status === "correct"
                ? "border-moss/40 bg-moss-wash text-moss"
                : "border-rust/40 bg-rust-wash text-rust"
            )}
          >
            {status === "correct" ? (
              <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0" aria-hidden="true" />
            ) : (
              <XCircle className="mt-0.5 h-4 w-4 shrink-0" aria-hidden="true" />
            )}
            <div>
              <p className="font-medium">
                {status === "correct"
                  ? `Correct — ${question.marks} ${question.marks === 1 ? "mark" : "marks"} awarded`
                  : `Not quite — correct answer: ${correct
                      .map((id) => optionLabel(question, id))
                      .join(", ")}`}
              </p>
              {status !== "correct" && (
                <p className="mt-0.5 text-[13px] text-ink-soft">
                  0 marks for this attempt. Read the explanation to see why.
                </p>
              )}
            </div>
          </div>
          <Explanation text={question.explanation} />
        </div>
      )}
    </div>
  );
}

export function Explanation({ text, title = "Explanation" }: { text: string; title?: string }) {
  return (
    <div className="rounded-lg border border-rule bg-paper/60 px-4 py-3.5">
      <p className="flex items-center gap-1.5 text-[11px] font-semibold uppercase tracking-[0.12em] text-muted-foreground">
        <Lightbulb className="h-3.5 w-3.5" aria-hidden="true" />
        {title}
      </p>
      <Markdown text={text} className="mt-2" />
    </div>
  );
}
