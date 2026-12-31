"use client";

import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { Clock, LogOut, Pause, Play, Send } from "lucide-react";
import type { Question } from "@/lib/types";
import type { ExamSession } from "@/lib/records";
import type { SelfAssessment } from "@/lib/grade";
import { getBank, orderQuestions } from "@/lib/content";
import { db } from "@/lib/db";
import { useNow } from "@/lib/hooks";
import { persistSession, submitSession } from "@/lib/attempts";
import {
  goToQuestion,
  markChecked,
  revealEssay,
  selectOption,
  setEssayText,
  setSelfAssessment,
  toggleFlag,
} from "@/lib/session";
import {
  activeMs,
  isExpired,
  pauseSession,
  rehydrateSession,
  remainingMs,
  resumeSession,
} from "@/lib/session-clock";
import { isAnswered } from "@/lib/question-utils";
import { Button, buttonVariants } from "@/components/ui/button";
import { Dialog } from "@/components/ui/dialog";
import { ErrorState, LoadingBlock } from "@/components/ui/loading";
import { cn, formatClock } from "@/lib/utils";
import { QuestionCard } from "./question-card";
import { QuestionPalette } from "./question-palette";

type LoadState = "loading" | "ready" | "missing";

const BLANK = { selectedOptionIds: [], timeSpentMs: 0 };

export function TakeSession({ sessionId }: { sessionId: string }) {
  const router = useRouter();
  const [state, setState] = useState<LoadState>("loading");
  const [session, setSession] = useState<ExamSession | null>(null);
  const [questions, setQuestions] = useState<Question[]>([]);
  const [error, setError] = useState<string | null>(null);
  const [confirmSubmit, setConfirmSubmit] = useState(false);
  const [confirmExit, setConfirmExit] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const now = useNow(500);

  const latest = useRef<ExamSession | null>(null);
  const debounceRef = useRef<number | null>(null);
  const submittingRef = useRef(false);

  // Load the attempt and rehydrate its clock.
  useEffect(() => {
    let alive = true;
    (async () => {
      if (!sessionId) {
        setState("missing");
        return;
      }
      const stored = await db.sessions.get(sessionId);
      if (!alive) return;
      if (!stored) {
        setState("missing");
        return;
      }
      if (stored.status === "completed" && stored.resultId) {
        router.replace(`/results/?resultId=${encodeURIComponent(stored.resultId)}`);
        return;
      }
      const bank = getBank(stored.subjectId)?.questions ?? [];
      const qs = orderQuestions(bank, stored.questionIds);
      if (qs.length === 0) {
        setState("missing");
        return;
      }
      let next = stored;
      if (stored.status === "active") {
        next = rehydrateSession(stored, Date.now());
        void persistSession(next);
      }
      latest.current = next;
      setQuestions(qs);
      setSession(next);
      setState("ready");
    })();
    return () => {
      alive = false;
    };
  }, [sessionId, router]);

  const flush = useCallback(() => {
    if (debounceRef.current != null) {
      window.clearTimeout(debounceRef.current);
      debounceRef.current = null;
    }
    if (latest.current) void persistSession(latest.current);
  }, []);

  // Save when the tab is hidden or closed, and on unmount.
  useEffect(() => {
    const onHide = () => {
      if (document.visibilityState === "hidden") flush();
    };
    window.addEventListener("pagehide", flush);
    document.addEventListener("visibilitychange", onHide);
    return () => {
      window.removeEventListener("pagehide", flush);
      document.removeEventListener("visibilitychange", onHide);
      flush();
    };
  }, [flush]);

  const commit = useCallback((next: ExamSession, immediate = false) => {
    if (next === latest.current) return;
    latest.current = next;
    setSession(next);
    if (debounceRef.current != null) {
      window.clearTimeout(debounceRef.current);
      debounceRef.current = null;
    }
    if (immediate) {
      void persistSession(next);
    } else {
      debounceRef.current = window.setTimeout(() => {
        debounceRef.current = null;
        if (latest.current) void persistSession(latest.current);
      }, 300);
    }
  }, []);

  const doSubmit = useCallback(
    async (auto: boolean) => {
      if (submittingRef.current) return;
      const current = latest.current;
      if (!current) return;
      submittingRef.current = true;
      setSubmitting(true);
      setError(null);
      try {
        if (debounceRef.current != null) {
          window.clearTimeout(debounceRef.current);
          debounceRef.current = null;
        }
        await persistSession(current);
        const result = await submitSession(current.id, { auto });
        latest.current = null;
        router.replace(`/results/?resultId=${encodeURIComponent(result.id)}`);
      } catch (err) {
        console.error(err);
        submittingRef.current = false;
        setSubmitting(false);
        setError("Could not save your submission. Check your browser storage and try again.");
      }
    },
    [router]
  );

  // Auto-submit when a running simulation hits its deadline.
  useEffect(() => {
    if (!session || now == null) return;
    if (session.status !== "active") return;
    if (isExpired(session, now)) void doSubmit(true);
  }, [session, now, doSubmit]);

  const currentIndex = session?.currentIndex ?? 0;
  useEffect(() => {
    window.scrollTo({ top: 0 });
  }, [currentIndex]);

  const qMap = useMemo(() => new Map(questions.map((q) => [q.id, q])), [questions]);

  if (state === "loading") {
    return (
      <div className="flex min-h-dvh items-center justify-center">
        <LoadingBlock label="Opening your attempt…" />
      </div>
    );
  }

  if (state === "missing" || !session || questions.length === 0) {
    return (
      <div className="flex min-h-dvh items-center justify-center px-5">
        <ErrorState
          title="Attempt not found"
          action={
            <Link href="/" className={buttonVariants({ size: "sm" })}>
              Back to subjects
            </Link>
          }
        >
          This attempt is not stored in this browser. It may have been erased, or it was created
          on another device.
        </ErrorState>
      </div>
    );
  }

  const isSimulation = session.mode === "simulation";
  const remaining = now != null ? remainingMs(session, now) : null;

  if (session.status === "paused") {
    return (
      <div className="flex min-h-dvh flex-col bg-paper">
        <main className="flex flex-1 items-center justify-center px-5 py-16">
          <div className="w-full max-w-md rounded-lg border border-border bg-card shadow-sm p-7 text-center">
            <span className="mx-auto flex h-12 w-12 items-center justify-center rounded-full bg-gold-wash text-gold">
              <Pause className="h-5 w-5" aria-hidden="true" />
            </span>
            <p className="eyebrow mt-5">Simulation paused</p>
            <h1 className="mt-1 text-2xl text-ink">Attempt paused</h1>
            <p className="mt-2 text-sm leading-relaxed text-ink-soft">
              The clock is frozen and your answers are saved. Resume when you are ready — the
              remaining time picks up exactly where it stopped.
            </p>
            <p className="mt-5 font-mono text-3xl font-semibold tabular-nums text-ink" role="timer">
              {remaining != null ? formatClock(remaining) : "--:--"}
            </p>
            <p className="mt-1 text-[11px] uppercase tracking-[0.14em] text-muted-foreground">
              remaining · {session.title}
            </p>
            <div className="mt-6 flex flex-col gap-2">
              <Button
                size="lg"
                onClick={() => {
                  const cur = latest.current ?? session;
                  commit(resumeSession(cur, Date.now()), true);
                }}
              >
                <Play className="h-4 w-4" aria-hidden="true" />
                Resume attempt
              </Button>
              <Link
                href={`/subjects/${session.subjectId}/`}
                className={buttonVariants({ variant: "ghost", size: "sm" })}
              >
                Back to subject
              </Link>
            </div>
          </div>
        </main>
      </div>
    );
  }

  const q = questions[currentIndex];
  const answer = (q && session.answers[q.id]) || BLANK;
  const total = session.questionIds.length;
  const answeredCount = session.questionIds.filter((id) =>
    isAnswered(qMap.get(id), session.answers[id])
  ).length;
  const unanswered = total - answeredCount;
  const essayCount = questions.filter((x) => x.type === "essay").length;
  const elapsed = now != null ? activeMs(session, now) : 0;
  const lowTime = isSimulation && remaining != null && remaining <= 5 * 60_000;

  let timeOnQuestionMs = 0;
  if (q && now != null) {
    const a = session.answers[q.id];
    if (a) {
      timeOnQuestionMs = a.timeSpentMs;
      if (a.segmentStartedAt != null) {
        const end = session.deadlineAt != null ? Math.min(now, session.deadlineAt) : now;
        timeOnQuestionMs += Math.max(0, end - a.segmentStartedAt);
      }
    }
  }

  function handleJump(index: number) {
    const cur = latest.current;
    if (!cur) return;
    commit(goToQuestion(cur, index, Date.now()), true);
  }
  function handleSelect(optionId: string) {
    const cur = latest.current;
    if (!cur || !q) return;
    commit(selectOption(cur, q, optionId, Date.now()));
  }
  function handleCheck() {
    const cur = latest.current;
    if (!cur || !q) return;
    commit(markChecked(cur, q.id, Date.now()), true);
  }
  function handleReveal() {
    const cur = latest.current;
    if (!cur || !q) return;
    commit(revealEssay(cur, q.id, Date.now()), true);
  }
  function handleSelfAssess(value: SelfAssessment) {
    const cur = latest.current;
    if (!cur || !q) return;
    commit(setSelfAssessment(cur, q.id, value, Date.now()), true);
  }
  function handleEssayChange(text: string) {
    const cur = latest.current;
    if (!cur || !q) return;
    commit(setEssayText(cur, q.id, text, Date.now()));
  }
  function handleFlag() {
    const cur = latest.current;
    if (!cur || !q) return;
    commit(toggleFlag(cur, q.id), true);
  }
  function handlePause() {
    const cur = latest.current;
    if (!cur) return;
    commit(pauseSession(cur, Date.now()), true);
  }
  function handleExit() {
    const cur = latest.current;
    if (!cur) return;
    if (cur.mode === "simulation") commit(pauseSession(cur, Date.now()), true);
    else flush();
    router.push(`/subjects/${cur.subjectId}/`);
  }

  const palette = (
    <QuestionPalette
      questions={questions}
      answers={session.answers}
      currentIndex={currentIndex}
      flagged={session.flagged}
      onJump={handleJump}
      className="mt-3"
    />
  );

  return (
    <div className="min-h-dvh bg-paper">
      <header className="sticky top-0 z-30 border-b border-rule bg-surface/95 backdrop-blur">
        <div className="mx-auto flex max-w-6xl flex-wrap items-center gap-2 px-3 py-2 sm:flex-nowrap sm:gap-3 sm:px-5">
          <Link
            href={`/subjects/${session.subjectId}/`}
            onClick={(e) => {
              e.preventDefault();
              setConfirmExit(true);
            }}
            className="inline-flex shrink-0 items-center gap-1.5 rounded-lg px-2 py-1.5 text-xs font-medium text-muted-foreground transition-colors hover:bg-ink/5 hover:text-ink"
            aria-label="Leave this attempt"
          >
            <LogOut className="h-4 w-4" aria-hidden="true" />
            <span className="hidden sm:inline">Exit</span>
          </Link>

          <div className="min-w-0 flex-1">
            <p className="truncate text-[13px] font-medium leading-tight text-ink">
              {session.title}
            </p>
            <p className="truncate text-[11px] leading-tight text-muted-foreground">
              {isSimulation ? "Exam simulation" : "Practice"} · {session.subjectName} · Question{" "}
              {currentIndex + 1} of {total}
            </p>
          </div>

          <div className="ml-auto flex shrink-0 items-center gap-2 max-[360px]:basis-full max-[360px]:justify-end">
            <div
              className={cn(
                "flex shrink-0 items-center gap-2 rounded-lg border px-2.5 py-1",
                lowTime ? "border-rust/40 bg-rust-wash" : "border-rule bg-paper/70"
              )}
            >
              <Clock
                className={cn("h-3.5 w-3.5", lowTime ? "text-rust" : "text-muted-foreground")}
                aria-hidden="true"
              />
              <div className="leading-none">
                <p
                  role="timer"
                  aria-label={
                    isSimulation
                      ? remaining != null
                        ? `${formatClock(remaining)} remaining`
                        : "Countdown timer"
                      : "Elapsed time"
                  }
                  className={cn(
                    "font-mono text-[15px] font-semibold tabular-nums",
                    lowTime ? "text-rust" : "text-ink"
                  )}
                >
                  {isSimulation
                    ? remaining != null
                      ? formatClock(remaining)
                      : "--:--"
                    : formatClock(elapsed)}
                </p>
                <p className="mt-0.5 text-[9px] uppercase tracking-[0.12em] text-muted-foreground">
                  {isSimulation ? "remaining" : "elapsed"}
                </p>
              </div>
            </div>

            {isSimulation && (
              <Button variant="secondary" size="sm" onClick={handlePause} aria-label="Pause attempt">
                <Pause className="h-3.5 w-3.5" aria-hidden="true" />
                <span className="hidden md:inline">Pause</span>
              </Button>
            )}
            <Button size="sm" onClick={() => setConfirmSubmit(true)} disabled={submitting}>
              <Send className="h-3.5 w-3.5" aria-hidden="true" />
              <span className="hidden sm:inline">{submitting ? "Submitting…" : "Submit"}</span>
              <span className="sr-only sm:hidden">Submit attempt</span>
            </Button>
          </div>
        </div>
      </header>

      <div className="mx-auto grid w-full max-w-6xl gap-6 px-4 py-6 sm:px-6 lg:grid-cols-[minmax(0,1fr)_270px]">
        <main id="main" className="min-w-0">
          {error && (
            <p
              role="alert"
              className="mb-4 rounded-lg border border-rust/40 bg-rust-wash px-4 py-3 text-sm text-rust"
            >
              {error}
            </p>
          )}

          <details className="mb-4 rounded-lg border border-border bg-card shadow-sm lg:hidden">
            <summary className="flex cursor-pointer list-none items-center justify-between gap-2 px-4 py-2.5 text-sm font-medium text-ink">
              Question palette
              <span className="text-xs font-normal text-muted-foreground">
                {answeredCount} / {total} answered
              </span>
            </summary>
            <div className="border-t border-rule p-4">{palette}</div>
          </details>

          {q ? (
            <QuestionCard
              question={q}
              answer={answer}
              mode={session.mode}
              flagged={Boolean(session.flagged[q.id])}
              timeOnQuestionMs={timeOnQuestionMs}
              onToggleFlag={handleFlag}
              onSelectOption={handleSelect}
              onCheck={handleCheck}
              onReveal={handleReveal}
              onSelfAssess={handleSelfAssess}
              onEssayChange={handleEssayChange}
            />
          ) : (
            <ErrorState title="Question unavailable">
              This question is missing from the bank for this subject.
            </ErrorState>
          )}

          <nav aria-label="Question navigation" className="mt-4 flex items-center justify-between gap-3">
            <Button
              variant="secondary"
              size="sm"
              onClick={() => handleJump(currentIndex - 1)}
              disabled={currentIndex === 0}
            >
              ← Previous
            </Button>
            <p className="font-mono text-xs text-muted-foreground">
              {currentIndex + 1} / {total}
            </p>
            {currentIndex < total - 1 ? (
              <Button size="sm" onClick={() => handleJump(currentIndex + 1)}>
                Next →
              </Button>
            ) : (
              <Button size="sm" variant="secondary" onClick={() => setConfirmSubmit(true)}>
                Finish attempt
              </Button>
            )}
          </nav>
        </main>

        <aside className="hidden lg:block">
          <div className="sticky top-20 space-y-4">
            <div className="rounded-lg border border-border bg-card shadow-sm p-4">
              <h2 className="text-[11px] font-semibold uppercase tracking-[0.14em] text-muted-foreground">
                Questions
              </h2>
              {palette}
            </div>
            <div className="rounded-lg border border-border bg-card shadow-sm p-4 text-[13px] leading-relaxed text-ink-soft">
              <h2 className="text-[11px] font-semibold uppercase tracking-[0.14em] text-muted-foreground">
                {answeredCount} of {total} answered
              </h2>
              <p className="mt-2">
                {isSimulation
                  ? "Flag questions to revisit them. You can move freely between questions — answers are saved as you go."
                  : "Check each answer as you go. Written answers reveal a full model answer and marking scheme."}
              </p>
              {session.instructions && (
                <p className="mt-2 border-t border-rule pt-2 text-xs text-muted-foreground">
                  {session.instructions}
                </p>
              )}
            </div>
          </div>
        </aside>
      </div>

      <Dialog
        open={confirmSubmit}
        onClose={() => {
          if (!submitting) setConfirmSubmit(false);
        }}
        title="Submit this attempt?"
        description="Your answers will be locked into an immutable result snapshot."
        size="sm"
        footer={
          <>
            <Button
              variant="secondary"
              size="sm"
              onClick={() => setConfirmSubmit(false)}
              disabled={submitting}
            >
              Keep working
            </Button>
            <Button
              size="sm"
              onClick={() => {
                setConfirmSubmit(false);
                void doSubmit(false);
              }}
              disabled={submitting}
            >
              {submitting ? "Submitting…" : "Submit & see results"}
            </Button>
          </>
        }
      >
        <div className="space-y-2.5 text-[13px]">
          <p>
            {answeredCount} of {total} questions answered
            {unanswered > 0 ? ` · ${unanswered} blank` : ""}.
          </p>
          {unanswered > 0 && (
            <p className="rounded-lg border border-gold/40 bg-gold-wash px-3 py-2 text-ink-soft">
              You still have {unanswered} unanswered {unanswered === 1 ? "question" : "questions"}.
              Blank answers score 0.
            </p>
          )}
          {essayCount > 0 && (
            <p>
              {essayCount} written {essayCount === 1 ? "answer is" : "answers are"} not graded
              automatically — you will self-assess {essayCount === 1 ? "it" : "them"} against the
              model answer in the review.
            </p>
          )}
        </div>
      </Dialog>

      <Dialog
        open={confirmExit}
        onClose={() => setConfirmExit(false)}
        title="Leave this attempt?"
        description={
          isSimulation
            ? "The simulation clock pauses and your answers are saved. Resume from the subject page whenever you like."
            : "Your progress is saved. You can resume from the subject page or practice hub."
        }
        size="sm"
        footer={
          <>
            <Button variant="secondary" size="sm" onClick={() => setConfirmExit(false)}>
              Keep working
            </Button>
            <Button size="sm" onClick={handleExit}>
              Save &amp; exit
            </Button>
          </>
        }
      />
    </div>
  );
}
