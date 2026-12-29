"use client";

import Link from "next/link";
import { ListChecks, Play, RotateCcw } from "lucide-react";
import { db } from "@/lib/db";
import { useLive } from "@/lib/hooks";
import type { ExamSession, ResultRecord } from "@/lib/records";
import { summarize } from "@/lib/grade";
import { Badge } from "@/components/ui/badge";
import { EmptyState } from "@/components/ui/empty-state";
import { formatDuration, formatShortDate } from "@/lib/utils";

export function ActiveSessions({ subjectId }: { subjectId: string }) {
  const sessions = useLive<ExamSession[]>(
    () =>
      db.sessions
        .where("subjectId")
        .equals(subjectId)
        .toArray()
        .then((list) =>
          list
            .filter((s) => s.status !== "completed")
            .sort((a, b) => b.updatedAt - a.updatedAt)
        ),
    [subjectId]
  );

  if (!sessions || sessions.length === 0) return null;

  return (
    <section
      aria-labelledby="continue-heading"
      className="rounded-lg border border-navy/25 bg-navy-wash/60 p-5"
    >
      <h2 id="continue-heading" className="font-serif text-lg text-ink">
        Pick up where you left off
      </h2>
      <ul className="mt-3 space-y-2">
        {sessions.map((s) => {
          const answered = s.questionIds.filter((id) => {
            const a = s.answers[id];
            return Boolean(
              a &&
                (a.selectedOptionIds.length > 0 ||
                  (a.essayText ?? "").trim().length > 0 ||
                  a.checked)
            );
          }).length;
          return (
            <li
              key={s.id}
              className="flex flex-wrap items-center justify-between gap-3 rounded-lg border border-border bg-card shadow-sm px-3.5 py-2.5"
            >
              <div className="min-w-0">
                <p className="truncate text-sm font-medium text-ink">{s.title}</p>
                <p className="mt-0.5 text-xs text-muted-foreground">
                  {s.mode === "simulation" ? "Simulation" : "Practice"} ·{" "}
                  {s.status === "paused" ? "Paused" : "In progress"} · {answered} of{" "}
                  {s.questionIds.length} answered
                </p>
              </div>
              <Link
                href={`/take/?session=${encodeURIComponent(s.id)}`}
                className="inline-flex items-center gap-1.5 rounded-lg bg-navy px-3 py-1.5 text-xs font-medium text-paper hover:bg-navy-soft"
              >
                <Play className="h-3.5 w-3.5" aria-hidden="true" /> Resume
              </Link>
            </li>
          );
        })}
      </ul>
    </section>
  );
}

export function RecentAttempts({ subjectId }: { subjectId: string }) {
  const results = useLive<ResultRecord[]>(
    () =>
      db.results
        .where("subjectId")
        .equals(subjectId)
        .toArray()
        .then((list) =>
          list.sort((a, b) => b.completedAt - a.completedAt).slice(0, 5)
        ),
    [subjectId]
  );

  if (!results) return null;

  return (
    <section aria-labelledby="recent-heading">
      <h2 id="recent-heading" className="font-serif text-xl text-ink">
        Recent attempts
      </h2>
      {results.length === 0 ? (
        <div className="mt-3">
          <EmptyState icon={ListChecks} title="No attempts yet">
            Start with a past paper in Exams, or practice a chapter question by question.
          </EmptyState>
        </div>
      ) : (
        <ul className="mt-3 divide-y divide-rule border-y border-rule">
          {results.map((r) => {
            const sum = summarize(r.questions, r.answers);
            return (
              <li
                key={r.id}
                className="flex flex-wrap items-center justify-between gap-3 py-3"
              >
                <div className="min-w-0">
                  <p className="truncate text-sm font-medium text-ink">{r.title}</p>
                  <p className="mt-0.5 text-xs text-muted-foreground">
                    {formatShortDate(r.completedAt)} ·{" "}
                    {r.mode === "simulation" ? "Simulation" : "Practice"} ·{" "}
                    {formatDuration(r.totalTimeMs)}
                  </p>
                </div>
                <div className="flex items-center gap-3">
                  <Badge tone={sum.percent >= 60 ? "moss" : "rust"}>
                    {sum.marksObtained}/{sum.totalMarks} · {Math.round(sum.percent)}%
                  </Badge>
                  <Link
                    href={`/results/?resultId=${encodeURIComponent(r.id)}`}
                    className="inline-flex items-center gap-1 text-[13px] font-medium text-navy underline-offset-2 hover:underline"
                  >
                    <RotateCcw className="h-3.5 w-3.5" aria-hidden="true" /> Review
                  </Link>
                </div>
              </li>
            );
          })}
        </ul>
      )}
    </section>
  );
}
