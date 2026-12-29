"use client";

import Link from "next/link";
import { ArrowLeft, Play, SquarePen } from "lucide-react";
import type { Question, Subject } from "@/lib/types";
import type { ExamSession } from "@/lib/records";
import { db } from "@/lib/db";
import { useLive } from "@/lib/hooks";
import { formatShortDate } from "@/lib/utils";
import { marksTotal, typeBreakdown, TYPE_LONG } from "@/lib/question-utils";
import { PageHeader } from "@/components/ui/page-header";
import { Badge } from "@/components/ui/badge";
import { Button, buttonVariants } from "@/components/ui/button";
import { useStartSession } from "@/features/engine/use-start-session";

export interface PracticeScopeProps {
  subject: Subject;
  eyebrow: string;
  title: string;
  backHref: string;
  backLabel: string;
  questions: Question[];
}

export function PracticeScope({
  subject,
  eyebrow,
  title,
  backHref,
  backLabel,
  questions,
}: PracticeScopeProps) {
  const start = useStartSession();
  const active = useLive<ExamSession | undefined>(
    () =>
      db.sessions
        .where("subjectId")
        .equals(subject.id)
        .toArray()
        .then((list) =>
          list
            .filter((s) => s.scope === title && s.status !== "completed")
            .sort((a, b) => b.updatedAt - a.updatedAt)[0]
        ),
    [subject.id, title]
  );

  async function startAll() {
    await start({
      subjectId: subject.id,
      subjectName: subject.name,
      origin: "practice",
      mode: "practice",
      examType: "practice",
      title,
      questionIds: questions.map((q) => q.id),
      scope: title,
    });
  }

  async function startOne(q: Question, index: number) {
    await start({
      subjectId: subject.id,
      subjectName: subject.name,
      origin: "practice",
      mode: "practice",
      examType: "practice",
      title: `${title} · Q${index + 1}`,
      questionIds: [q.id],
      scope: title,
    });
  }

  return (
    <div>
      <Link
        href={backHref}
        className="mb-4 inline-flex items-center gap-1.5 text-[13px] font-medium text-muted-foreground transition-colors hover:text-ink"
      >
        <ArrowLeft className="h-3.5 w-3.5" aria-hidden="true" /> {backLabel}
      </Link>
      <PageHeader
        eyebrow={eyebrow}
        title={title}
        description={`${questions.length} questions · ${marksTotal(questions)} marks · ${typeBreakdown(questions)}`}
        actions={
          <>
            <Button onClick={startAll} disabled={questions.length === 0}>
              <Play className="h-4 w-4" aria-hidden="true" /> Start practice
            </Button>
            <Link
              href={`/subjects/${subject.id}/mocks/#builder`}
              className={buttonVariants({ variant: "secondary" })}
            >
              Timed paper from this scope
            </Link>
          </>
        }
      />

      {active && (
        <div className="mb-6 flex flex-wrap items-center justify-between gap-3 rounded-lg border border-navy/25 bg-navy-wash/60 px-4 py-3">
          <p className="text-sm text-ink">
            <span className="font-medium">Practice in progress</span> —{" "}
            {active.questionIds.length} question{active.questionIds.length === 1 ? "" : "s"} ·{" "}
            updated {formatShortDate(active.updatedAt)}
          </p>
          <Link
            href={`/take/?session=${encodeURIComponent(active.id)}`}
            className={buttonVariants({ size: "sm" })}
          >
            <Play className="h-3.5 w-3.5" aria-hidden="true" /> Resume
          </Link>
        </div>
      )}

      <p className="mb-3 text-sm text-ink-soft">
        Or pick a single question to practice on its own. Answers are checked instantly; written
        questions reveal a full model answer and marking scheme.
      </p>

      <ol className="divide-y divide-rule border-y border-rule">
        {questions.map((q, i) => (
          <li key={q.id} className="flex flex-wrap items-start gap-3 py-3.5">
            <span className="w-7 shrink-0 pt-0.5 font-mono text-xs text-muted-foreground">
              {String(i + 1).padStart(2, "0")}
            </span>
            <div className="min-w-0 flex-1 basis-64">
              <p className="line-clamp-2 text-sm leading-relaxed text-ink">{q.questionText}</p>
              <p className="mt-1.5 flex flex-wrap items-center gap-1.5">
                <Badge tone={q.type === "essay" ? "gold" : "navy"}>{TYPE_LONG[q.type]}</Badge>
                <Badge tone="outline">
                  {q.marks} {q.marks === 1 ? "mark" : "marks"}
                </Badge>
                {q.sectionId && <Badge tone="neutral">§ {q.sectionId}</Badge>}
                <Badge tone="neutral">{q.difficulty}</Badge>
              </p>
            </div>
            <Button variant="secondary" size="sm" onClick={() => startOne(q, i)}>
              <SquarePen className="h-3.5 w-3.5" aria-hidden="true" /> Practice
            </Button>
          </li>
        ))}
      </ol>
    </div>
  );
}
