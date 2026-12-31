"use client";

import { useId } from "react";
import { Flag } from "lucide-react";
import type { Question } from "@/lib/types";
import type { SessionAnswer } from "@/lib/records";
import type { SelfAssessment } from "@/lib/grade";
import { TYPE_LONG } from "@/lib/question-utils";
import { Badge } from "@/components/ui/badge";
import { Markdown } from "@/components/ui/markdown";
import { cn, formatClock } from "@/lib/utils";
import { OptionList } from "./option-list";
import { EssayResponse } from "./essay-response";
import { ReportIssueControl } from "@/components/report/report-issue-control";

export interface QuestionCardProps {
  question: Question;
  answer: SessionAnswer;
  mode: "practice" | "simulation";
  flagged: boolean;
  timeOnQuestionMs?: number;
  onToggleFlag?: () => void;
  onSelectOption?: (optionId: string) => void;
  onCheck?: () => void;
  onReveal?: () => void;
  onSelfAssess?: (value: SelfAssessment) => void;
  onEssayChange?: (text: string) => void;
}

const BLANK_ANSWER: SessionAnswer = { selectedOptionIds: [], timeSpentMs: 0 };

export function QuestionCard({
  question,
  answer = BLANK_ANSWER,
  mode,
  flagged,
  timeOnQuestionMs,
  onToggleFlag,
  onSelectOption,
  onCheck,
  onReveal,
  onSelfAssess,
  onEssayChange,
}: QuestionCardProps) {
  const promptId = useId();
  const practice = mode === "practice";

  return (
    <article className="rounded-lg border border-border bg-card shadow-sm">
      <div className="flex flex-wrap items-center justify-between gap-2 border-b border-rule px-5 py-3 sm:px-7">
        <div className="flex flex-wrap items-center gap-1.5">
          <Badge tone="navy">{TYPE_LONG[question.type]}</Badge>
          <Badge tone="outline">
            {question.marks} {question.marks === 1 ? "mark" : "marks"}
          </Badge>
          {question.sectionId && <Badge tone="neutral">§ {question.sectionId}</Badge>}
          <Badge tone="neutral">{question.chapterId.toUpperCase()}</Badge>
          {question.type === "essay" && question.timeLimitMinutes ? (
            <Badge tone="gold">suggested ~{question.timeLimitMinutes} min</Badge>
          ) : null}
        </div>
        <div className="flex flex-wrap items-center justify-end gap-2">
          {timeOnQuestionMs != null && timeOnQuestionMs > 0 && (
            <span
              className="font-mono text-[11px] tabular-nums text-muted-foreground"
              title="Time spent on this question"
            >
              {formatClock(timeOnQuestionMs)}
            </span>
          )}
          <ReportIssueControl question={question} variant="button" />
          {onToggleFlag && (
            <button
              type="button"
              onClick={onToggleFlag}
              aria-pressed={flagged}
              aria-label={flagged ? "Remove flag from this question" : "Flag this question for review"}
              className={cn(
                "inline-flex items-center gap-1 rounded-lg border px-2 py-1 text-[11px] font-medium transition-colors",
                flagged
                  ? "border-gold/40 bg-gold-wash text-gold"
                  : "border-rule text-muted-foreground hover:border-rule-strong hover:text-ink"
              )}
            >
              <Flag className={cn("h-3.5 w-3.5", flagged && "fill-current")} aria-hidden="true" />
              {flagged ? "Flagged" : "Flag"}
            </button>
          )}
        </div>
      </div>

      <div className="px-5 py-5 sm:px-7 sm:py-6">
        <div id={promptId}>
          <Markdown
            text={question.questionText}
            className="text-[16.5px] !text-ink sm:text-[17px]"
          />
        </div>

        {question.context?.code && (
          <pre className="mt-4 overflow-x-auto rounded-lg bg-ink px-4 py-3 font-mono text-[12.5px] leading-relaxed text-[#f3efe4]">
            <code>{question.context.code}</code>
          </pre>
        )}

        {question.type === "essay" ? (
          <EssayResponse
            question={question}
            answer={answer}
            practice={practice}
            onEssayChange={onEssayChange}
            onReveal={onReveal}
            onSelfAssess={onSelfAssess}
          />
        ) : (
          <OptionList
            question={question}
            answer={answer}
            practice={practice}
            onSelectOption={onSelectOption}
            onCheck={onCheck}
          />
        )}
      </div>
    </article>
  );
}
