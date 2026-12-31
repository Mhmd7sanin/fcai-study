"use client";

import { useMemo, useState } from "react";
import { MessageSquareWarning } from "lucide-react";
import { cn } from "@/lib/utils";
import { getSubject } from "@/lib/content";
import type { Question } from "@/lib/types";
import { ReportIssueDialog } from "./report-issue-dialog";
import type { ReportTarget } from "@/lib/report-issue";

/**
 * Drop-in "Report issue" button for a question. Owns its dialog state and
 * builds the report target (subject name + current URL) on open.
 */
export function ReportIssueControl({
  question,
  variant = "icon",
  className,
}: {
  question: Question;
  variant?: "icon" | "button";
  className?: string;
}) {
  const [open, setOpen] = useState(false);

  const target = useMemo<ReportTarget>(
    () => ({
      subjectId: question.subjectId,
      subjectName: getSubject(question.subjectId)?.name,
      question,
    }),
    [question]
  );

  const label = `Report an issue with question ${question.id}`;
  return (
    <>
      {variant === "icon" ? (
        <button
          type="button"
          onClick={() => setOpen(true)}
          aria-label={label}
          title="Report an issue with this question"
          className={cn(
            "inline-flex shrink-0 items-center justify-center rounded-lg border border-rule p-1.5 text-muted-foreground transition-colors hover:border-rust/50 hover:bg-rust-wash hover:text-rust focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-rust/40",
            className
          )}
        >
          <MessageSquareWarning className="h-3.5 w-3.5" aria-hidden="true" />
        </button>
      ) : (
        <button
          type="button"
          onClick={() => setOpen(true)}
          aria-label={label}
          title="Report an issue with this question"
          className={cn(
            "inline-flex shrink-0 items-center gap-1 whitespace-nowrap rounded-lg border border-rule px-2 py-1 text-[11px] font-medium text-muted-foreground transition-colors hover:border-rust/50 hover:bg-rust-wash hover:text-rust focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-rust/40",
            className
          )}
        >
          <MessageSquareWarning className="h-3.5 w-3.5" aria-hidden="true" />
          Report
        </button>
      )}
      <ReportIssueDialog open={open} onClose={() => setOpen(false)} target={target} />
    </>
  );
}
