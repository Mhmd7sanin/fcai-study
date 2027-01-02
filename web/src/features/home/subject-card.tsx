"use client";

import Link from "next/link";
import { ArrowRight } from "lucide-react";
import type { Subject } from "@/lib/types";
import { Badge } from "@/components/ui/badge";
import { cn, formatExamDate } from "@/lib/utils";
import { useNow } from "@/lib/hooks";
import { ExamMoment } from "@/features/shell/countdown";
import { SubjectIcon, subjectAccent } from "@/features/shell/subject-icon";
import { SubjectStudyTime } from "@/features/study-time/subject-study-time";

export function SubjectCard({ subject }: { subject: Subject }) {
  const accent = subjectAccent(subject);
  const available = subject.status === "available";
  const now = useNow(1000);

  const body = (
    <article
      className={cn(
        "group flex h-full flex-col rounded-xl p-6 ring-1 transition-all duration-200",
        available
          ? "bg-card text-card-foreground shadow-sm ring-foreground/10 group-hover:-translate-y-0.5 group-hover:shadow-md group-hover:ring-foreground/20"
          : "border border-dashed border-border bg-muted/40 text-muted-foreground"
      )}
    >
      <div className="flex items-start justify-between gap-4">
        <span
          className={cn(
            "flex size-11 items-center justify-center rounded-lg border ring-1 ring-foreground/5",
            accent.border,
            accent.wash,
            accent.text
          )}
        >
          <SubjectIcon subject={subject} className="size-5" />
        </span>
        <span className="text-right leading-tight">
          <span className="block text-[11px] font-semibold uppercase tracking-[0.14em] text-muted-foreground">
            {subject.courseCode}
          </span>
          <span className="block text-[11px] text-muted-foreground">{subject.shortName}</span>
        </span>
      </div>

      <h3 className="mt-5 text-[22px] font-semibold leading-tight tracking-tight text-card-foreground">
        {subject.name}
      </h3>
      <p className="mt-2 text-sm leading-relaxed text-muted-foreground">{subject.description}</p>
      {available && (
        <div id={`subject-study-time-${subject.id}`} className="mt-2">
          <SubjectStudyTime
            subjectId={subject.id}
            className="text-xs text-muted-foreground"
          />
        </div>
      )}

      <div className="flex-1" aria-hidden="true" />
      <div className="mt-5 flex items-end justify-between gap-3 border-t border-border pt-4">
        <div className="min-w-0">
          <p className="text-[10px] font-semibold uppercase tracking-[0.12em] text-muted-foreground">
            Final exam ·{" "}
            {formatExamDate(subject.examSchedule.examDate, subject.examSchedule.timezone)}
          </p>
          {available ? (
            <ExamMoment schedule={subject.examSchedule} now={now} compact />
          ) : (
            <p className="mt-1 text-[13px] text-muted-foreground">Content in preparation</p>
          )}
        </div>
        {available ? (
          <span className="inline-flex shrink-0 items-center gap-1.5 text-sm font-medium text-foreground">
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
      aria-describedby={`subject-study-time-${subject.id}`}
      className="block h-full rounded-xl focus-visible:outline-none focus-visible:ring-3 focus-visible:ring-ring/50"
    >
      {body}
    </Link>
  );
}
