"use client";

import { Eye } from "lucide-react";
import type { EssayQuestion } from "@/lib/types";
import type { SessionAnswer } from "@/lib/records";
import type { SelfAssessment } from "@/lib/grade";
import { Button } from "@/components/ui/button";
import { Markdown } from "@/components/ui/markdown";
import { cn } from "@/lib/utils";

const CHOICES: { value: SelfAssessment; label: string; tone: string }[] = [
  { value: "correct", label: "Full marks", tone: "border-moss/50 bg-moss-wash text-moss" },
  { value: "partial", label: "Partially correct", tone: "border-gold/50 bg-gold-wash text-gold" },
  { value: "incorrect", label: "Incorrect / missed it", tone: "border-rust/50 bg-rust-wash text-rust" },
];

function marksFor(value: SelfAssessment, marks: number): string {
  if (value === "correct") return `${marks} / ${marks}`;
  if (value === "partial") return `${Math.round(marks * 5) / 10} / ${marks} (half credit)`;
  return `0 / ${marks}`;
}

export function EssayResponse({
  question,
  answer,
  practice,
  onEssayChange,
  onReveal,
  onSelfAssess,
}: {
  question: EssayQuestion;
  answer: SessionAnswer;
  practice: boolean;
  onEssayChange?: (text: string) => void;
  onReveal?: () => void;
  onSelfAssess?: (value: SelfAssessment) => void;
}) {
  const text = answer.essayText ?? "";
  const words = text.trim() ? text.trim().split(/\s+/).length : 0;
  const revealed = practice && Boolean(answer.revealed);
  const locked = revealed || !onEssayChange;

  return (
    <div className="mt-5">
      <label htmlFor="essay-answer" className="sr-only">
        Your written answer
      </label>
      <textarea
        id="essay-answer"
        value={text}
        readOnly={locked}
        onChange={(e) => onEssayChange?.(e.target.value)}
        placeholder="Write your answer here, structured the way you would on paper…"
        rows={13}
        className={cn(
          "w-full resize-y rounded-lg border border-rule-strong bg-surface px-4 py-3 font-mono text-[13.5px] leading-relaxed text-ink placeholder:text-muted-foreground/80 focus:border-navy focus:outline-none focus:ring-2 focus:ring-navy/20",
          locked && "bg-paper/60 text-ink-soft"
        )}
      />
      <div className="mt-1.5 flex flex-wrap items-center justify-between gap-2 text-xs text-muted-foreground">
        <span>
          {words} {words === 1 ? "word" : "words"} · {text.length} characters
        </span>
        <span>
          {practice
            ? "Write first, then compare with the model answer and mark yourself."
            : "Saved automatically. Written answers are self-assessed in the review."}
        </span>
      </div>

      {practice && !revealed && (
        <div className="mt-4 flex flex-wrap items-center gap-3">
          <Button onClick={onReveal} disabled={text.trim().length === 0}>
            <Eye className="h-4 w-4" aria-hidden="true" />
            Reveal model answer
          </Button>
          <p className="text-xs leading-relaxed text-muted-foreground">
            Your written answer locks once you reveal the model answer.
          </p>
        </div>
      )}

      {revealed && (
        <div className="mt-5 space-y-4">
          <section
            aria-label="Model answer"
            className="rounded-lg border border-border bg-card shadow-sm p-4"
          >
            <p className="eyebrow !text-[10px]">Model answer</p>
            <Markdown text={question.modelAnswer} className="mt-2" />
          </section>

          <section aria-label="Marking scheme">
            <h3 className="flex items-baseline justify-between gap-2 text-sm font-semibold text-ink">
              Marking scheme
              <span className="font-mono text-xs font-normal text-muted-foreground">
                {question.marks} marks
              </span>
            </h3>
            <ol className="mt-2 divide-y divide-rule rounded-lg border border-border bg-card shadow-sm">
              {question.markingScheme.map((row, i) => (
                <li
                  key={`${row.criterion}-${i}`}
                  className="flex items-start justify-between gap-3 px-3.5 py-2 text-[13px] leading-relaxed"
                >
                  <span className="text-ink-soft">{row.criterion}</span>
                  <span className="shrink-0 font-mono text-xs text-ink">
                    {row.marks} {row.marks === 1 ? "mark" : "marks"}
                  </span>
                </li>
              ))}
            </ol>
          </section>

          {question.commonMistakes.length > 0 && (
            <section aria-label="Common mistakes">
              <h3 className="text-sm font-semibold text-ink">Common mistakes</h3>
              <ul className="mt-1.5 list-disc space-y-1 pl-5 text-[13px] leading-relaxed text-ink-soft">
                {question.commonMistakes.map((m, i) => (
                  <li key={i}>{m}</li>
                ))}
              </ul>
            </section>
          )}

          <section
            aria-label="Self-assessment"
            className="rounded-lg border border-rule bg-paper/60 p-4"
          >
            <h3 className="text-sm font-semibold text-ink">How did you do?</h3>
            <p className="mt-0.5 text-xs leading-relaxed text-muted-foreground">
              Compare your answer with the scheme above and pick the closest match. You can change
              this later in the review.
            </p>
            <div role="radiogroup" aria-label="Self-assessment" className="mt-3 grid gap-2 sm:grid-cols-3">
              {CHOICES.map((c) => {
                const active = answer.selfAssessment === c.value;
                return (
                  <button
                    key={c.value}
                    type="button"
                    role="radio"
                    aria-checked={active}
                    onClick={() => onSelfAssess?.(c.value)}
                    className={cn(
                      "rounded-lg border px-3 py-2.5 text-left text-[13px] transition-colors",
                      active
                        ? c.tone
                        : "border-rule bg-surface text-ink-soft hover:border-rule-strong"
                    )}
                  >
                    <span className="block font-medium">{c.label}</span>
                    <span className="mt-0.5 block font-mono text-[11px] opacity-80">
                      {marksFor(c.value, question.marks)}
                    </span>
                  </button>
                );
              })}
            </div>
            {answer.selfAssessment && (
              <p role="status" className="mt-3 text-xs text-ink-soft">
                Recorded:{" "}
                <span className="font-medium text-ink">
                  {marksFor(answer.selfAssessment, question.marks)}
                </span>
                . This attempt is now scored.
              </p>
            )}
          </section>
        </div>
      )}
    </div>
  );
}
