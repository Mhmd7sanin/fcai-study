"use client";

import Link from "next/link";
import { ArrowRight, Bookmark } from "lucide-react";
import type { Question, Subject } from "@/lib/types";
import { getBank } from "@/lib/content";
import { db } from "@/lib/db";
import { useLive } from "@/lib/hooks";
import { marksTotal, typeBreakdown } from "@/lib/question-utils";
import { PageHeader } from "@/components/ui/page-header";
import { Badge } from "@/components/ui/badge";

function ScopeCard({
  href,
  index,
  title,
  sub,
  questions,
}: {
  href: string;
  index?: string;
  title: string;
  sub?: string;
  questions: Question[];
}) {
  const empty = questions.length === 0;
  return (
    <Link
      href={href}
      aria-disabled={empty}
      className={
        empty
          ? "pointer-events-none block rounded-lg border border-dashed border-rule p-4 opacity-55"
          : "group block rounded-lg border border-border bg-card shadow-sm p-4 transition-colors hover:border-ink/45"
      }
    >
      <span className="flex items-start gap-3">
        {index && (
          <span className="font-serif text-2xl leading-none text-rule-strong">{index}</span>
        )}
        <span className="min-w-0 flex-1">
          <span className="flex items-start justify-between gap-2">
            <span className="font-medium leading-snug text-ink">{title}</span>
            <ArrowRight
              className="mt-0.5 h-4 w-4 shrink-0 text-muted-foreground transition-transform group-hover:translate-x-0.5"
              aria-hidden="true"
            />
          </span>
          {sub && <span className="mt-0.5 block text-xs text-muted-foreground">{sub}</span>}
          <span className="mt-1.5 block text-xs text-ink-soft">
            {empty
              ? "No questions yet"
              : `${questions.length} questions · ${marksTotal(questions)} marks · ${typeBreakdown(questions)}`}
          </span>
        </span>
      </span>
    </Link>
  );
}

export function PracticeHub({ subject }: { subject: Subject }) {
  const base = `/subjects/${subject.id}`;
  const questions = getBank(subject.id)?.questions ?? [];
  // Practice is scoped the way the subject's syllabus is organized
  // (docs/content-pipeline/adding-a-subject.md): chapter-based subjects show
  // chapters only, lecture-based subjects show lectures only.
  const showChapters = subject.organizationType !== "lecture";
  const showLectures = subject.organizationType !== "chapter";
  const hubTitle =
    subject.organizationType === "lecture"
      ? "By Lecture"
      : subject.organizationType === "chapter"
        ? "By Chapter"
        : "By Chapter or Lecture";
  const hubDescription =
    subject.organizationType === "lecture"
      ? "Untimed practice with instant checking and full model answers. Pick a lecture, or jump straight into one question. For exam conditions use Exams or Mocks."
      : subject.organizationType === "chapter"
        ? "Untimed practice with instant checking and full model answers. Pick a chapter, or jump straight into one question. For exam conditions use Exams or Mocks."
        : "Untimed practice with instant checking and full model answers. Pick a chapter or lecture, or jump straight into one question. For exam conditions use Exams or Mocks.";
  const savedCount = useLive<number>(
    () => db.savedQuestions.where("subjectId").equals(subject.id).count(),
    [subject.id]
  );

  return (
    <div>
      <PageHeader eyebrow="Practice" title={hubTitle} description={hubDescription} />

      <Link
        href={`${base}/saved/`}
        className="mb-9 flex flex-wrap items-center justify-between gap-3 rounded-lg border border-border bg-card shadow-sm px-4 py-3 transition-colors hover:border-ink/45"
      >
        <span className="flex items-center gap-2.5 text-sm font-medium text-ink">
          <Bookmark className="h-4 w-4 text-navy" aria-hidden="true" /> Saved questions
        </span>
        <span className="flex items-center gap-2 text-xs text-muted-foreground">
          {savedCount == null ? "…" : `${savedCount} saved`}
          <ArrowRight className="h-3.5 w-3.5" aria-hidden="true" />
        </span>
      </Link>

      {showChapters && (
      <section aria-labelledby="chapters-heading" className="mb-10">
        <div className="flex items-baseline justify-between gap-3 border-b border-rule pb-2">
          <h2 id="chapters-heading" className="font-serif text-xl text-ink">
            Chapters
          </h2>
          <Badge tone="outline">{subject.chapters.length}</Badge>
        </div>
        <div className="mt-4 grid gap-3 lg:grid-cols-2">
          {subject.chapters.map((ch) => {
            const qs = questions.filter((q) => q.chapterId === ch.id);
            return (
              <ScopeCard
                key={ch.id}
                href={`${base}/practice/chapter/${ch.id}/`}
                index={String(ch.number).padStart(2, "0")}
                title={ch.title}
                sub={`Sections ${ch.range}`}
                questions={qs}
              />
            );
          })}
        </div>
      </section>
      )}

      {showLectures && (
      <section aria-labelledby="lectures-heading">
        <div className="flex items-baseline justify-between gap-3 border-b border-rule pb-2">
          <h2 id="lectures-heading" className="font-serif text-xl text-ink">
            Lectures
          </h2>
          <Badge tone="outline">{subject.lectures.length}</Badge>
        </div>
        <div className="mt-4 grid gap-3 lg:grid-cols-2">
          {subject.lectures.map((lec) => {
            const qs = questions.filter((q) => q.lectureId === lec.id);
            return (
              <ScopeCard
                key={lec.id}
                href={`${base}/practice/lecture/${lec.id}/`}
                title={lec.title}
                sub={lec.chapterId.toUpperCase()}
                questions={qs}
              />
            );
          })}
        </div>
      </section>
      )}
    </div>
  );
}
