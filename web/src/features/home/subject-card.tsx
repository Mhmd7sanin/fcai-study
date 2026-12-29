"use client";

import Link from "next/link";
import { ArrowRight } from "lucide-react";
import type { Subject } from "@/lib/types";
import { Badge } from "@/components/ui/badge";
import { cn, formatExamDate } from "@/lib/utils";
import { useNow } from "@/lib/hooks";
import { ExamMoment } from "@/features/shell/countdown";
import { SubjectIcon, subjectAccent } from "@/features/shell/subject-icon";

export function SubjectCard({ subject }: { subject: Subject }) {
  const accent = subjectAccent(subject);
  const available = subject.status === "available";
  const now = useNow(1000);

  const body = (
    <article
      className={cn(
        "group flex h-full flex-col rounded-[4px] border p-6 transition-colors",
        available
          ? "border-rule bg-surface group-hover:border-ink/50"
          : "border-dashed border-rule-strong bg-surface/50"
      )}
    >
      <div className="flex items-start justify-between gap-4">
        <span
          className={cn(
            "flex h-11 w-11 items-center justify-center rounded-[4px] border",
            accent.border,
            accent.wash,
            accent.text
          )}
        >
          <SubjectIcon subject={subject} className="h-5 w-5" />
        </span>
        <span className="text-right leading-tight">
          <span className="block text-[11px] font-semibold uppercase tracking-[0.14em] text-muted">
            {subject.courseCode}
          </span>
          <span className="block text-[11px] text-muted">{subject.shortName}</span>
        </span>
      </div>

      <h3 className="mt-5 font-serif text-[22px] leading-tight text-ink">{subject.name}</h3>
      <p className="mt-2 text-sm leading-relaxed text-ink-soft">{subject.description}</p>

      <div className="mt-5 flex items-end justify-between gap-3 border-t border-rule pt-4">
        <div className="min-w-0">
          <p className="text-[10px] font-semibold uppercase tracking-[0.12em] text-muted">
            Final exam ·{" "}
            {formatExamDate(subject.examSchedule.examDate, subject.examSchedule.timezone)}
          </p>
          {available ? (
            <ExamMoment schedule={subject.examSchedule} now={now} compact />
          ) : (
            <p className="mt-1 text-[13px] text-muted">Content in preparation</p>
          )}
        </div>
        {available ? (
          <span className="inline-flex shrink-0 items-center gap-1.5 text-sm font-medium text-navy">
            Enter
            <ArrowRight
              className="h-4 w-4 transition-transform group-hover:translate-x-0.5"
              aria-hidden="true"
            />
          </span>
        ) : (
          <Badge tone="outline">Coming soon</Badge>
        )}
      </div>
    </article>
  );

  if (!available) {
    return (
      <div aria-disabled="true" className="h-full cursor-default">
        {body}
      </div>
    );
  }
  return (
    <Link
      href={`/subjects/${subject.id}/`}
      aria-label={`Enter ${subject.name} (${subject.courseCode})`}
      className="block h-full rounded-[4px] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-navy"
    >
      {body}
    </Link>
  );
}
