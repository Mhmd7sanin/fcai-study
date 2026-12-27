"use client";

import { useState, useRef, useEffect, useCallback } from "react";
import { useRouter } from "next/navigation";
import { db } from "@/lib/db";
import { McqQuestion } from "@/components/exam-mcq";
import { MsqQuestion } from "@/components/exam-msq";
import { TrueFalseQuestion } from "@/components/exam-true-false";
import { ExamTimer } from "@/components/exam-timer";

type Question = {
  id: string;
  type: "mcq" | "msq" | "true_false" | "essay";
  difficulty: "easy" | "medium" | "hard";
  marks: number;
  questionText: string;
  options?: { id: string; text: string }[];
  correctAnswerId?: string;
  correctOptionIds?: string[];
  correctAnswer?: boolean;
  explanation: string;
  sourceFilename: string;
  historicalExamRef?: string;
};

type StudentAnswer = {
  selectedOptionId: string | null;
  selectedOptionIds: string[];
  essayText: string;
  revealed: boolean;
  thinkingMs?: number;
  selfAssessment?: "correct" | "partially_correct" | "incorrect";
};

interface Props {
  subjectId: string;
  examId: string;
  mode: "practice" | "simulation";
  shuffleQuestions: boolean;
  showTimer: boolean;
}

const EMPTY_ANSWER: StudentAnswer = {
  selectedOptionId: null,
  selectedOptionIds: [],
  essayText: "",
  revealed: false,
};

export function ExamTakeClient({
  subjectId,
  examId,
  mode,
  shuffleQuestions,
  showTimer,
}: Props) {
  const router = useRouter();

  const [questions, setQuestions] = useState<Question[]>([]);
  const [loading, setLoading] = useState(true);
  const [index, setIndex] = useState(0);
  const [answers, setAnswers] = useState<Record<string, StudentAnswer>>({});
  const [sessionStarted, setSessionStarted] = useState(false);
  const [isPaused, setIsPaused] = useState(false);
  const [pauseStart, setPauseStart] = useState<number | null>(null);

  const shownAt = useRef<number | null>(null);
  const sessionRef = useRef<{
    id: string;
    startedAt: string;
    deadlineAt: string;
    totalPausedMs: number;
  } | null>(null);

  const q = questions[index];
  const a = answers[q?.id ?? ""] ?? { ...EMPTY_ANSWER };

  useEffect(() => {
    let cancelled = false;
    fetch("/data/computer-architecture/bank.json")
      .then((res) => res.json())
      .then((data: { questions: Question[] }) => {
        if (cancelled) return;
        const all = data.questions;
        const filtered = all.filter((x) => x.historicalExamRef === examId);
        setQuestions(filtered.length ? filtered : all);
        setLoading(false);
      })
      .catch(() => {
        setLoading(false);
      });
    return () => { cancelled = true; };
  }, [examId]);

  useEffect(() => {
    let cancelled = false;
    (async () => {
      const existing = await db.examSessions
        .where("subjectId")
        .equals(subjectId)
        .filter((s) => s.examRefId === examId && s.status === "in_progress")
        .last();
      if (cancelled) return;
      if (existing) {
        sessionRef.current = {
          id: existing.id,
          startedAt: existing.startedAt,
          deadlineAt: existing.deadlineAt ?? new Date().toISOString(),
          totalPausedMs: existing.totalPausedMs,
        };
        setIndex(existing.currentQuestionIndex);
        setAnswers(existing.answers as unknown as Record<string, StudentAnswer>);
        setIsPaused(!!existing.pausedAt);
        setSessionStarted(true);
      }
    })();
    return () => { cancelled = true; };
  }, [subjectId, examId]);

  const startSession = useCallback(async () => {
    const now = new Date().toISOString();
    const durationMinutes = mode === "simulation" ? 120 : 60;
    const deadline = new Date(Date.now() + durationMinutes * 60 * 1000).toISOString();
    const s = {
      id: `${subjectId}-${examId}-${Date.now()}`,
      subjectId,
      examRefId: examId,
      mode,
      startedAt: now,
      deadlineAt: deadline,
      pausedAt: undefined,
      totalPausedMs: 0,
      currentQuestionIndex: 0,
      questionOrder: questions.map((x) => x.id),
      optionOrderByKey: {},
      answers: {},
      status: "in_progress" as const,
    };
    await db.examSessions.put(s);
    sessionRef.current = { id: s.id, startedAt: now, deadlineAt: deadline, totalPausedMs: 0 };
    setIndex(0);
    setSessionStarted(true);
    shownAt.current = Date.now();
  }, [subjectId, examId, mode, questions]);

  useEffect(() => {
    if (!sessionStarted && questions.length > 0 && !loading) {
      startSession();
    }
  }, [sessionStarted, questions.length, loading, startSession]);

  const session = sessionRef.current;
  const remaining = session
    ? Math.max(
        0,
        new Date(session.deadlineAt).getTime() -
          Date.now() -
          session.totalPausedMs -
          (isPaused && pauseStart ? Date.now() - pauseStart : 0),
      )
    : 0;
  const expired = remaining <= 0;

  const recordThinking = useCallback(() => {
    if (shownAt.current && q) {
      const existing = answers[q.id] ?? { ...EMPTY_ANSWER };
      setAnswers((p) => ({
        ...p,
        [q.id]: {
          ...existing,
          thinkingMs:
            (existing.thinkingMs ?? 0) + Date.now() - (shownAt.current ?? Date.now()),
        },
      }));
      shownAt.current = null;
    }
  }, [q, answers]);

  const startThinking = useCallback(() => {
    shownAt.current = Date.now();
  }, []);

  const selectOption = useCallback(
    (id: string) => {
      if (expired) return;
      if (mode === "simulation" && a.revealed) return;
      if (!q) return;
      recordThinking();
      setAnswers((p) => {
        const existing = p[q.id] ?? { ...EMPTY_ANSWER };
        return {
          ...p,
          [q.id]: {
            ...existing,
            selectedOptionId: id,
            revealed:
              mode === "practice" ? true : existing.revealed ?? false,
          },
        };
      });
      shownAt.current = Date.now();
      if (mode === "practice") {
        setIndex((i) => Math.min(i + 1, questions.length - 1));
      }
    },
    [expired, mode, a, q, recordThinking, questions.length],
  );

  const toggleMsq = useCallback(
    (id: string) => {
      if (expired) return;
      if (!q) return;
      recordThinking();
      setAnswers((p) => {
        const existing = p[q.id] ?? { ...EMPTY_ANSWER };
        const ids = [...(existing.selectedOptionIds ?? [])];
        const i = ids.indexOf(id);
        if (i >= 0) ids.splice(i, 1);
        else ids.push(id);
        return {
          ...p,
          [q.id]: {
            ...existing,
            selectedOptionIds: ids,
            revealed:
              mode === "practice" ? true : existing.revealed ?? false,
          },
        };
      });
      shownAt.current = Date.now();
    },
    [expired, mode, q, recordThinking],
  );

  const changeEssay = useCallback(
    (text: string) => {
      if (!q) return;
      setAnswers((p) => {
        const existing = p[q.id] ?? { ...EMPTY_ANSWER };
        return { ...p, [q.id]: { ...existing, essayText: text } };
      });
    },
    [q],
  );

  const selfAssess = useCallback(
    (value: "correct" | "partially_correct" | "incorrect") => {
      if (!q) return;
      setAnswers((p) => {
        const existing = p[q.id] ?? { ...EMPTY_ANSWER };
        return {
          ...p,
          [q.id]: { ...existing, selfAssessment: value },
        };
      });
    },
    [q],
  );

  const next = useCallback(() => {
    if (mode === "simulation" && !a.selectedOptionId && q?.type !== "essay") return;
    recordThinking();
    setIndex((i) => Math.min(i + 1, questions.length - 1));
    startThinking();
  }, [mode, a, q, questions.length, recordThinking, startThinking]);

  const prev = useCallback(() => {
    recordThinking();
    setIndex((i) => Math.max(i - 1, 0));
    startThinking();
  }, [recordThinking, startThinking]);

  const pause = useCallback(async () => {
    if (!session) return;
    setIsPaused(true);
    setPauseStart(Date.now());
    await db.examSessions.update(session.id, {
      pausedAt: new Date().toISOString(),
    });
  }, [session]);

  const resume = useCallback(async () => {
    if (!session || !pauseStart) return;
    const pausedMs = Date.now() - pauseStart;
    setIsPaused(false);
    setPauseStart(null);
    await db.examSessions.update(session.id, {
      pausedAt: undefined,
      totalPausedMs: session.totalPausedMs + pausedMs,
    });
    if (sessionRef.current) {
      sessionRef.current.totalPausedMs += pausedMs;
    }
  }, [session, pauseStart]);

  const finish = useCallback(async () => {
    recordThinking();
    const now = new Date().toISOString();
    const totalMarks = questions.reduce((s, x) => s + x.marks, 0);
    let correct = 0;
    let incorrect = 0;
    let unanswered = 0;
    let totalThinking = 0;

    questions.forEach((x) => {
      const aa = answers[x.id];
      totalThinking += aa?.thinkingMs ?? 0;
      if (
        !aa ||
        (!aa.selectedOptionId &&
          aa.essayText.length === 0 &&
          aa.selectedOptionIds.length === 0)
      ) {
        unanswered++;
        return;
      }
      if (x.type === "mcq" && aa.selectedOptionId === x.correctOptionIds?.[0]) {
        correct++;
      } else if (
        x.type === "true_false" &&
        aa.selectedOptionId === (x.correctAnswer ? "true" : "false")
      ) {
        correct++;
      } else if (x.type === "msq") {
        const ids = new Set(aa.selectedOptionIds);
        const c = new Set(x.correctOptionIds ?? []);
        if ([...ids].every((id) => c.has(id)) && ids.size === c.size) {
          correct++;
        } else {
          incorrect++;
        }
      } else {
        incorrect++;
      }
    });

    const result = {
      id: `result-${Date.now()}`,
      subjectId,
      examRefId: examId,
      mode,
      startedAt: session?.startedAt ?? now,
      finishedAt: now,
      totalTimeMs: session?.startedAt
        ? Date.now() - new Date(session.startedAt).getTime() -
          session.totalPausedMs
        : 0,
      totalThinkingMs: totalThinking,
      score: {
        correct,
        incorrect,
        unanswered,
        marksObtained: correct,
        totalMarks,
        percent:
          totalMarks > 0 ? Math.round((correct / totalMarks) * 100) : 0,
      },
      questionsSnapshot: questions,
      answersSnapshot: answers,
      config: { mode, shuffleQuestions, showTimer },
    };

    await db.examResults.put(result as unknown as never);
    await db.examSessions
      .where("examRefId")
      .equals(examId)
      .modify({ status: "completed" });

    router.push(`/subjects/${subjectId}/results?resultId=${result.id}`);
  }, [
    subjectId,
    examId,
    mode,
    session,
    questions,
    answers,
    shuffleQuestions,
    showTimer,
    router,
    recordThinking,
  ]);

  useEffect(() => {
    startThinking();
  }, [index, startThinking]);

  const progress =
    questions.length > 0 ? ((index + 1) / questions.length) * 100 : 0;

  const isAnswered =
    q?.type === "essay"
      ? a.essayText.length > 0
      : q?.type === "msq"
        ? a.selectedOptionIds.length > 0
        : a.selectedOptionId !== null;

  if (loading) {
    return (
      <div className="container py-12 text-center">
        <p className="text-muted-foreground">Loading questions…</p>
      </div>
    );
  }

  if (questions.length === 0) {
    return (
      <div className="container py-12 text-center">
        <h1 className="text-2xl font-serif font-bold text-foreground">
          No questions available
        </h1>
        <p className="text-muted-foreground mt-2">
          No questions found for exam {examId}.
        </p>
      </div>
    );
  }

  if (expired) {
    return (
      <div className="container py-12 text-center">
        <div className="rounded-xl border border-destructive/20 bg-destructive/5 p-8">
          <h1 className="text-2xl font-serif font-bold text-destructive">
            Time expired
          </h1>
          <p className="text-muted-foreground mt-2">
            The examination time has ended.
          </p>
          <button
            onClick={finish}
            className="mt-6 rounded-lg bg-primary px-4 py-2 text-sm font-medium text-primary-foreground hover:bg-primary/90 transition-colors"
          >
            Submit Exam
          </button>
        </div>
      </div>
    );
  }

  return (
    <div className="container py-6 max-w-3xl mx-auto">
      <header className="flex items-center justify-between mb-6">
        <div>
          <h1 className="text-lg font-serif font-bold text-foreground">
            {mode === "practice" ? "Practice" : "Exam Simulation"}
          </h1>
          <p className="text-xs text-muted-foreground">
            Question {index + 1} of {questions.length}
          </p>
        </div>
        <div className="flex items-center gap-3">
          {showTimer && (
            <ExamTimer
              deadlineAt={session?.deadlineAt ?? null}
              isPaused={isPaused}
              totalPausedMs={session?.totalPausedMs ?? 0}
              onTimeExpired={() => {}}
              onTick={() => {}}
            />
          )}
          <span className="text-xs text-muted-foreground">
            {mode === "practice" ? "Practice mode" : "Timed exam"}
          </span>
        </div>
      </header>

      <div className="w-full h-1 bg-muted rounded-full overflow-hidden mb-6">
        <div
          className="h-full bg-primary transition-all duration-300"
          style={{ width: `${progress}%` }}
        />
      </div>

      <div className="rounded-xl border border-border bg-card p-6 mb-6 min-h-[500px]">
        <div className="text-sm text-muted-foreground mb-4">
          {q?.type === "mcq"
            ? "Multiple Choice"
            : q?.type === "msq"
              ? "Multiple Select"
              : q?.type === "true_false"
                ? "True / False"
                : "Essay"}
        </div>
        <h2 className="text-lg font-serif font-semibold text-foreground mb-4">
          {q?.questionText}
        </h2>

        <div className="space-y-3">
          {q?.type === "mcq" ? (
            <McqQuestion
              options={q.options ?? []}
              selectedOptionId={a.selectedOptionId ?? null}
              onSelect={selectOption}
              disabled={isPaused || (mode === "simulation" && a.revealed)}
              revealed={a.revealed}
              correctOptionId={q.correctOptionIds?.[0]}
            />
          ) : q?.type === "msq" ? (
            <MsqQuestion
              options={q.options ?? []}
              selectedOptionIds={a.selectedOptionIds}
              onToggle={toggleMsq}
              disabled={isPaused || (mode === "simulation" && a.revealed)}
              revealed={a.revealed}
              correctOptionIds={q.correctOptionIds ?? []}
            />
          ) : q?.type === "true_false" ? (
            <TrueFalseQuestion
              selectedOptionId={a.selectedOptionId ?? null}
              onSelect={selectOption}
              disabled={isPaused || (mode === "simulation" && a.revealed)}
              revealed={a.revealed}
              correctAnswer={q.correctAnswer}
            />
          ) : (
            <div className="border rounded-lg p-4">
              <label className="block text-sm font-medium text-foreground mb-2">
                Your answer
              </label>
              <textarea
                value={a.essayText}
                onChange={(e) => changeEssay(e.target.value)}
                disabled={isPaused}
                className="w-full h-48 rounded border border-border p-2 text-sm focus:border-primary focus:ring-1 focus:ring-primary/20"
                rows={10}
              />
              {a.revealed && (
                <div className="mt-4 p-3 rounded border border-primary/20 bg-primary/5">
                  <p className="text-xs font-semibold text-primary mb-1">
                    Model answer
                  </p>
                  <p className="text-sm text-muted-foreground">
                    {q?.explanation}
                  </p>
                </div>
              )}
              {!a.revealed && (
                <div className="mt-4">
                  <button
                    onClick={() => selfAssess("correct")}
                    className="mr-2 rounded border border-border px-3 py-1 text-xs hover:bg-accent transition-colors"
                  >
                    Correct
                  </button>
                  <button
                    onClick={() => selfAssess("partially_correct")}
                    className="mr-2 rounded border border-border px-3 py-1 text-xs hover:bg-accent transition-colors"
                  >
                    Partially Correct
                  </button>
                  <button
                    onClick={() => selfAssess("incorrect")}
                    className="rounded border border-border px-3 py-1 text-xs hover:bg-accent transition-colors"
                  >
                    Incorrect
                  </button>
                </div>
              )}
            </div>
          )}
        </div>

        {mode === "practice" && a.revealed && q?.type === "mcq" && (
          <div className="mt-6 p-4 rounded-lg border border-primary/20 bg-primary/5">
            <h4 className="text-sm font-semibold text-primary mb-2">
              {a.selectedOptionId === q.correctOptionIds?.[0]
                ? "Correct ✅"
                : "Incorrect ❌"}
            </h4>
            <p className="text-sm text-muted-foreground">{q.explanation}</p>
          </div>
        )}
      </div>

      <footer className="flex items-center justify-between">
        <button
          onClick={prev}
          disabled={index === 0}
          className="rounded-lg border border-border px-4 py-2 text-sm disabled:opacity-50 transition-colors"
        >
          Previous
        </button>

        <div className="text-xs text-muted-foreground">
          {isAnswered ? "Answered" : "Not answered"}
        </div>

        <div className="flex items-center gap-2">
          {index === questions.length - 1 ? (
            <button
              onClick={finish}
              disabled={expired}
              className="rounded-lg bg-primary px-4 py-2 text-sm font-medium text-primary-foreground hover:bg-primary/90 transition-colors"
            >
              Submit Exam
            </button>
          ) : (
            <button
              onClick={next}
              disabled={
                mode === "simulation" &&
                !isAnswered &&
                q?.type !== "essay"
              }
              className="rounded-lg border border-border px-4 py-2 text-sm disabled:opacity-50 transition-colors"
            >
              Next
            </button>
          )}
        </div>
      </footer>

      <div className="mt-4 flex items-center gap-2">
        {!isPaused ? (
          <button
            onClick={pause}
            className="rounded-lg border border-border px-4 py-2 text-sm text-muted-foreground hover:bg-accent transition-colors"
          >
            Pause
          </button>
        ) : (
          <button
            onClick={resume}
            className="rounded-lg border border-border px-4 py-2 text-sm text-primary hover:bg-primary/50 transition-colors"
          >
            Resume
          </button>
        )}
      </div>
    </div>
  );
}
