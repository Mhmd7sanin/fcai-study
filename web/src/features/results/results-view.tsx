"use client";

import { useEffect, useMemo, useState } from "react";
import Link from "next/link";
import {
  ArrowLeft,
  ArrowUp,
  RotateCcw,
  Timer,
  TriangleAlert,
} from "lucide-react";
import type { ResultRecord } from "@/lib/records";
import type { AnswerStatus } from "@/lib/grade";
import { statusFor, summarize, timingStats } from "@/lib/grade";
import type { SelfAssessment } from "@/lib/grade";
import { getSubject } from "@/lib/content";
import { db } from "@/lib/db";
import { useLive } from "@/lib/hooks";
import { toggleSavedQuestion, updateEssayAssessment } from "@/lib/attempts";
import { Button, buttonVariants } from "@/components/ui/button";
import { ErrorState, LoadingBlock } from "@/components/ui/loading";
import { Select } from "@/components/ui/form";
import { cn, formatDateTime, formatDuration, formatShortDate } from "@/lib/utils";
import { QuestionReview } from "./question-review";

type Filter = "all" | AnswerStatus | "flagged";
type Sort = "order" | "time-desc" | "marks-desc" | "status";

const STATUS_ORDER: AnswerStatus[] = ["incorrect", "partial", "pending", "unanswered", "correct"];

const SORT_LABEL: Record<Sort, string> = {
  order: "Paper order",
  "time-desc": "Longest spent first",
  "marks-desc": "Highest marks first",
  status: "Needs review first",
};

function retakeHref(r: ResultRecord): { href: string; label: string } {
  const base = `/subjects/${r.subjectId}`;
  if (r.origin === "practice") return { href: `${base}/practice/`, label: "Practice again" };
  if (r.origin === "generated") return { href: `${base}/mocks/#builder`, label: "Generate another" };
  if (r.origin === "mock" && r.examId) return { href: `${base}/mocks/${r.examId}/`, label: "Retake this mock" };
  if (r.examId) return { href: `${base}/exams/${r.examId}/`, label: "Retake this paper" };
  return { href: `${base}/exams/`, label: "Back to past papers" };
}

export function ResultsView({ resultId }: { resultId: string }) {
  const [result, setResult] = useState<ResultRecord | null | undefined>(undefined);
  const [filter, setFilter] = useState<Filter>("all");
  const [sort, setSort] = useState<Sort>("order");

  useEffect(() => {
    let alive = true;
    db.results
      .get(resultId)
      .then((r) => {
        if (alive) setResult(r ?? null);
      })
      .catch(() => {
        if (alive) setResult(null);
      });
    return () => {
      alive = false;
    };
  }, [resultId]);

  const savedIds = useLive<string[]>(
    async () => {
      const sid = result?.subjectId;
      if (!sid) return [];
      const list = await db.savedQuestions.where("subjectId").equals(sid).toArray();
      return list.map((r) => r.questionId);
    },
    [result?.subjectId]
  );
  const savedSet = useMemo(() => new Set(savedIds ?? []), [savedIds]);

  if (result === undefined) {
    return (
      <div className="flex min-h-dvh items-center justify-center">
        <LoadingBlock label="Loading your review…" />
      </div>
    );
  }

  if (result === null) {
    return (
      <div className="flex min-h-dvh items-center justify-center px-5">
        <ErrorState
          title="Review not found"
          action={
            <Link href="/" className={buttonVariants({ size: "sm" })}>
              Back to subjects
            </Link>
          }
        >
          This result snapshot is not stored in this browser. It may have been erased, or it was
          created on another device.
        </ErrorState>
      </div>
    );
  }

  const subject = getSubject(result.subjectId);
  const sum = summarize(result.questions, result.answers);
  const timing = timingStats(result.questions, result.answers);
  const timedRows = timing.rows.filter((r) => r.ms > 0);
  const fastest = timedRows.length
    ? timedRows.reduce((a, b) => (a.ms <= b.ms ? a : b))
    : null;
  const slowest = timedRows.length
    ? timedRows.reduce((a, b) => (a.ms >= b.ms ? a : b))
    : null;

  const items = result.questions.map((q, index) => {
    const ans = result.answers[q.id];
    const status = statusFor(q, ans ?? { selectedOptionIds: [] });
    return { q, index, ans, status, flagged: Boolean(ans?.flagged) };
  });

  const counts: Record<Filter, number> = {
    all: items.length,
    correct: 0,
    partial: 0,
    incorrect: 0,
    pending: 0,
    unanswered: 0,
    flagged: 0,
  };
  for (const it of items) {
    counts[it.status]++;
    if (it.flagged) counts.flagged++;
  }

  const filters: { id: Filter; label: string; tone: string }[] = [
    { id: "all", label: "All", tone: "border-navy bg-navy text-paper" },
    { id: "incorrect", label: "Incorrect", tone: "border-rust bg-rust text-paper" },
    { id: "partial", label: "Partial", tone: "border-gold bg-gold text-paper" },
    { id: "pending", label: "To self-assess", tone: "border-gold bg-gold text-paper" },
    { id: "unanswered", label: "Unanswered", tone: "border-ink bg-ink text-paper" },
    { id: "correct", label: "Correct", tone: "border-moss bg-moss text-paper" },
    { id: "flagged", label: "Flagged", tone: "border-gold bg-gold text-paper" },
  ];

  const filtered = items.filter((it) =>
    filter === "all" ? true : filter === "flagged" ? it.flagged : it.status === filter
  );
  const sorted = [...filtered].sort((a, b) => {
    if (sort === "time-desc") return (b.ans?.timeSpentMs ?? 0) - (a.ans?.timeSpentMs ?? 0);
    if (sort === "marks-desc") return b.q.marks - a.q.marks || a.index - b.index;
    if (sort === "status") {
      const d = STATUS_ORDER.indexOf(a.status) - STATUS_ORDER.indexOf(b.status);
      return d !== 0 ? d : a.index - b.index;
    }
    return a.index - b.index;
  });

  const retake = retakeHref(result);
  const backHref = `/subjects/${result.subjectId}/`;
  const modeLabel = result.mode === "simulation" ? "Simulation" : "Practice";
  const typeLabel =
    result.examType === "final"
      ? "Final exam"
      : result.examType === "midterm"
        ? "Midterm"
        : result.examType === "mock"
          ? "Mock exam"
          : "Practice";

  async function handleAssess(questionId: string, value: SelfAssessment) {
    if (!result) return;
    const updated = await updateEssayAssessment(result.id, questionId, value);
    if (updated) setResult(updated);
  }

  return (
    <div className="min-h-dvh bg-paper">
      <header className="border-b border-rule bg-surface">
        <div className="mx-auto flex w-full max-w-5xl items-center justify-between gap-3 px-5 py-3.5 sm:px-8">
          <Link
            href={backHref}
            className="inline-flex items-center gap-1.5 text-[13px] font-medium text-muted-foreground transition-colors hover:text-ink"
          >
            <ArrowLeft className="h-3.5 w-3.5" aria-hidden="true" />
            {subject?.shortName ?? "Subject"}
          </Link>
          <span className="eyebrow !text-[10px]">Result · immutable snapshot</span>
        </div>
      </header>

      <main id="main" className="mx-auto w-full max-w-5xl px-5 py-8 sm:px-8 sm:py-10">
        <div className="flex flex-wrap items-start justify-between gap-4">
          <div className="min-w-0 max-w-2xl">
            <p className="eyebrow">
              {typeLabel} · {modeLabel}
              {result.autoSubmitted ? " · auto-submitted" : ""}
            </p>
            <h1 className="mt-1 text-[28px] leading-tight text-ink sm:text-[32px]">
              {result.title}
            </h1>
            <p className="mt-2 text-[13px] text-muted-foreground">
              {formatDateTime(result.completedAt)} · {formatDuration(result.totalTimeMs)}
              {result.pausedMs > 0 ? ` · paused ${formatDuration(result.pausedMs)}` : ""}
              {subject ? ` · ${subject.courseCode ?? subject.shortName}` : ""}
            </p>
          </div>
          <div className="flex flex-wrap gap-2">
            <Link href={retake.href} className={buttonVariants({ variant: "secondary", size: "sm" })}>
              <RotateCcw className="h-3.5 w-3.5" aria-hidden="true" />
              {retake.label}
            </Link>
            <Link href={`/subjects/${result.subjectId}/saved/`} className={buttonVariants({ variant: "ghost", size: "sm" })}>
              Saved questions
            </Link>
          </div>
        </div>

        {result.autoSubmitted && (
          <p className="mt-4 flex items-start gap-2 rounded-lg border border-gold/50 bg-gold-wash px-4 py-3 text-[13px] leading-relaxed text-ink-soft">
            <TriangleAlert className="mt-0.5 h-4 w-4 shrink-0 text-gold" aria-hidden="true" />
            The clock reached zero before you submitted, so this attempt was submitted
            automatically with the answers saved at that moment.
          </p>
        )}

        <div className="mt-6 grid gap-4 lg:grid-cols-[minmax(0,1.15fr)_minmax(0,1fr)]">
          <section
            aria-label="Score summary"
            className="rounded-lg border border-border bg-card shadow-sm p-5"
          >
            <div className="flex flex-wrap items-end justify-between gap-4">
              <div>
                <p className="eyebrow !text-[10px]">Score</p>
                <p className="mt-1 font-serif text-[44px] leading-none text-ink">
                  {Math.round(sum.percent)}
                  <span className="text-2xl text-muted-foreground">%</span>
                </p>
                <p className="mt-1.5 text-sm text-ink-soft">
                  {sum.marksObtained} of {sum.totalMarks} marks
                  {sum.pending > 0 ? " · pending written answers not yet counted" : ""}
                </p>
              </div>
              <div className="grid grid-cols-3 gap-x-5 gap-y-2 text-center sm:grid-cols-5">
                {(
                  [
                    ["correct", "Correct", "text-moss"],
                    ["partial", "Partial", "text-gold"],
                    ["incorrect", "Incorrect", "text-rust"],
                    ["unanswered", "Blank", "text-ink-soft"],
                    ["pending", "To assess", "text-gold"],
                  ] as const
                ).map(([key, label, tone]) => (
                  <div key={key}>
                    <p className={cn("font-mono text-xl font-semibold tabular-nums", tone)}>
                      {sum[key]}
                    </p>
                    <p className="text-[10px] uppercase tracking-[0.1em] text-muted-foreground">{label}</p>
                  </div>
                ))}
              </div>
            </div>
            <div
              role="progressbar"
              aria-label="Score"
              aria-valuemin={0}
              aria-valuemax={100}
              aria-valuenow={Math.round(sum.percent)}
              className="mt-4 h-2 overflow-hidden rounded-full bg-rule/70"
            >
              <div
                className={cn(
                  "h-full rounded-full",
                  sum.percent >= 60 ? "bg-moss" : sum.percent >= 40 ? "bg-gold" : "bg-rust"
                )}
                style={{ width: `${Math.min(100, Math.max(0, sum.percent))}%` }}
              />
            </div>
            {sum.pending > 0 && (
              <p className="mt-3 rounded-lg border border-gold/40 bg-gold-wash px-3 py-2 text-[13px] leading-relaxed text-ink-soft">
                {sum.pending} written {sum.pending === 1 ? "answer is" : "answers are"} waiting
                for self-assessment — they count as 0 until you mark them below.
              </p>
            )}
          </section>

          <section
            aria-label="Timing"
            className="rounded-lg border border-border bg-card shadow-sm p-5"
          >
            <p className="flex items-center gap-1.5 eyebrow !text-[10px]">
              <Timer className="h-3.5 w-3.5" aria-hidden="true" /> Timing
            </p>
            <dl className="mt-3 grid grid-cols-2 gap-x-4 gap-y-3 text-sm">
              <div>
                <dt className="text-xs text-muted-foreground">Total time</dt>
                <dd className="font-mono font-medium text-ink">{formatDuration(result.totalTimeMs)}</dd>
              </div>
              <div>
                <dt className="text-xs text-muted-foreground">Average / question</dt>
                <dd className="font-mono font-medium text-ink">{formatDuration(timing.averageMs)}</dd>
              </div>
              <div>
                <dt className="text-xs text-muted-foreground">Quickest</dt>
                <dd className="font-medium text-ink">
                  {fastest ? `Q${fastest.index + 1} · ${formatDuration(fastest.ms)}` : "—"}
                </dd>
              </div>
              <div>
                <dt className="text-xs text-muted-foreground">Longest</dt>
                <dd className="font-medium text-ink">
                  {slowest ? `Q${slowest.index + 1} · ${formatDuration(slowest.ms)}` : "—"}
                </dd>
              </div>
            </dl>
            <p className="mt-3 border-t border-rule pt-2.5 text-xs leading-relaxed text-muted-foreground">
              {result.timed
                ? `Timed paper · ${result.durationMinutes} minutes${result.pausedMs > 0 ? " · pauses excluded" : ""}.`
                : "Untimed attempt — elapsed answering time is shown, with pauses excluded."}
            </p>
          </section>
        </div>

        <section id="review" aria-labelledby="review-heading" className="mt-10 scroll-mt-4">
          <div className="flex flex-wrap items-baseline justify-between gap-2">
            <h2 id="review-heading" className="font-serif text-2xl text-ink">
              Question review
            </h2>
            <p className="text-xs text-muted-foreground">
              Showing {sorted.length} of {items.length} · {formatShortDate(result.completedAt)}
            </p>
          </div>

          <div className="mt-3 flex flex-col gap-3 border-y border-rule py-3.5 lg:flex-row lg:items-center lg:justify-between">
            <div role="group" aria-label="Filter questions" className="flex flex-wrap gap-1.5">
              {filters.map((f) => {
                const active = filter === f.id;
                return (
                  <button
                    key={f.id}
                    type="button"
                    aria-pressed={active}
                    onClick={() => setFilter(f.id)}
                    className={cn(
                      "inline-flex items-center gap-1.5 rounded-lg border px-2.5 py-1.5 text-xs font-medium transition-colors",
                      active
                        ? f.tone
                        : "border-rule bg-surface text-ink-soft hover:border-rule-strong hover:text-ink",
                      counts[f.id] === 0 && !active && "opacity-50"
                    )}
                  >
                    {f.label}
                    <span className={cn("font-mono text-[10px]", active ? "opacity-80" : "text-muted-foreground")}>
                      {counts[f.id]}
                    </span>
                  </button>
                );
              })}
            </div>
            <div className="flex items-center gap-2">
              <label htmlFor="review-sort" className="text-xs text-muted-foreground">
                Sort
              </label>
              <Select
                id="review-sort"
                value={sort}
                onChange={(e) => setSort(e.target.value as Sort)}
                className="h-8 w-auto min-w-44 text-xs"
              >
                {(Object.keys(SORT_LABEL) as Sort[]).map((s) => (
                  <option key={s} value={s}>
                    {SORT_LABEL[s]}
                  </option>
                ))}
              </Select>
            </div>
          </div>

          {sorted.length === 0 ? (
            <div className="mt-6 rounded-lg border border-dashed border-rule-strong px-6 py-10 text-center text-sm text-ink-soft">
              No questions match this filter.{" "}
              <Button variant="ghost" size="sm" onClick={() => setFilter("all")}>
                Show all
              </Button>
            </div>
          ) : (
            <div className="mt-5 space-y-4">
              {sorted.map((it) => (
                <QuestionReview
                  key={it.q.id}
                  question={it.q}
                  answer={it.ans}
                  index={it.index}
                  saved={savedSet.has(it.q.id)}
                  onToggleSaved={() => void toggleSavedQuestion(result.subjectId, it.q.id)}
                  onAssess={(v) => void handleAssess(it.q.id, v)}
                />
              ))}
            </div>
          )}
        </section>

        <div className="mt-8 flex flex-wrap items-center justify-between gap-3 border-t border-rule pt-5">
          <Link href={backHref} className={buttonVariants({ variant: "ghost", size: "sm" })}>
            <ArrowLeft className="h-3.5 w-3.5" aria-hidden="true" /> Back to {subject?.shortName ?? "subject"}
          </Link>
          <a
            href="#main"
            className="inline-flex items-center gap-1.5 text-[13px] font-medium text-navy underline-offset-2 hover:underline"
          >
            <ArrowUp className="h-3.5 w-3.5" aria-hidden="true" /> Back to top
          </a>
        </div>
      </main>
    </div>
  );
}
