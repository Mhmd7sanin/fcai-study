"use client";

import Link from "next/link";
import { Bookmark, Compass, Play, Trash2 } from "lucide-react";
import type { Subject } from "@/lib/types";
import type { SavedQuestionRecord } from "@/lib/records";
import { getBank } from "@/lib/content";
import { db } from "@/lib/db";
import { useLive } from "@/lib/hooks";
import { toggleSavedQuestion } from "@/lib/attempts";
import { useStartSession } from "@/features/engine/use-start-session";
import { PageHeader } from "@/components/ui/page-header";
import { Badge } from "@/components/ui/badge";
import { Button, buttonVariants } from "@/components/ui/button";
import { EmptyState } from "@/components/ui/empty-state";
import { TYPE_LONG } from "@/lib/question-utils";
import { formatShortDate } from "@/lib/utils";

export function SavedList({ subject }: { subject: Subject }) {
  const start = useStartSession();
  const questions = getBank(subject.id)?.questions ?? [];
  const byId = new Map(questions.map((q) => [q.id, q]));
  const base = `/subjects/${subject.id}`;

  const saved = useLive<SavedQuestionRecord[]>(
    () =>
      db.savedQuestions
        .where("subjectId")
        .equals(subject.id)
        .toArray()
        .then((list) => list.sort((a, b) => b.savedAt - a.savedAt)),
    [subject.id]
  );

  const rows = (saved ?? [])
    .map((rec) => ({ rec, question: byId.get(rec.questionId) }))
    .filter((r): r is { rec: SavedQuestionRecord; question: NonNullable<typeof r.question> } => Boolean(r.question));

  async function practiceOne(questionId: string, title: string) {
    await start({
      subjectId: subject.id,
      subjectName: subject.name,
      origin: "practice",
      mode: "practice",
      examType: "practice",
      title,
      questionIds: [questionId],
      scope: title,
    });
  }

  return (
    <div>
      <PageHeader
        eyebrow="Practice"
        title="Saved Questions"
        description="Questions you bookmarked while reviewing results. Saved in this browser only — practice one on its own, or remove it when you have mastered it."
      />

      {saved === undefined ? null : rows.length === 0 ? (
        <EmptyState
          icon={Bookmark}
          title="Nothing saved yet"
          action={
            <Link href={`${base}/practice/`} className={buttonVariants({ variant: "secondary", size: "sm" })}>
              <Compass className="h-3.5 w-3.5" aria-hidden="true" /> Browse practice
            </Link>
          }
        >
          While reviewing a finished attempt, press the bookmark icon on any question to keep it
          here for another look.
        </EmptyState>
      ) : (
        <ul className="space-y-3">
          {rows.map(({ rec, question }) => {
            const title = `Saved · ${question.chapterId.toUpperCase()}${
              question.sectionId ? ` §${question.sectionId}` : ""
            } · ${TYPE_LONG[question.type]}`;
            return (
              <li
                key={rec.questionId}
                className="rounded-lg border border-border bg-card shadow-sm px-4 py-3.5 sm:px-5"
              >
                <div className="flex flex-wrap items-center gap-1.5">
                  <Badge tone="navy">{TYPE_LONG[question.type]}</Badge>
                  <Badge tone="outline">
                    {question.marks} {question.marks === 1 ? "mark" : "marks"}
                  </Badge>
                  {question.sectionId && <Badge tone="neutral">§ {question.sectionId}</Badge>}
                  <Badge tone="neutral">{question.chapterId.toUpperCase()}</Badge>
                  <span className="ml-auto text-[11px] text-muted-foreground">
                    saved {formatShortDate(rec.savedAt)}
                  </span>
                </div>
                <p className="mt-2 line-clamp-3 text-sm leading-relaxed text-ink">
                  {question.questionText.replace(/[#*`_>]/g, "").replace(/\s+/g, " ")}
                </p>
                <div className="mt-3 flex flex-wrap items-center gap-2">
                  <Button size="sm" onClick={() => void practiceOne(question.id, title)}>
                    <Play className="h-3.5 w-3.5" aria-hidden="true" /> Practice this question
                  </Button>
                  <Button
                    size="sm"
                    variant="ghost"
                    onClick={() => void toggleSavedQuestion(subject.id, question.id)}
                  >
                    <Trash2 className="h-3.5 w-3.5" aria-hidden="true" /> Remove
                  </Button>
                  <Link
                    href={`${base}/practice/chapter/${question.chapterId}/`}
                    className="text-[13px] font-medium text-navy underline-offset-2 hover:underline"
                  >
                    Practice {question.chapterId.toUpperCase()} instead
                  </Link>
                </div>
              </li>
            );
          })}
        </ul>
      )}
    </div>
  );
}
