"use client";

import { useState, useRef, useEffect } from "react";
import { useRouter } from "next/navigation";
import { db, type ExamResult } from "@/lib/db";
import { cn } from "@/lib/utils";

const MOCK_QUESTIONS = [
  {
    id: "q1",
    type: "mcq" as const,
    questionText: "Which of the following is NOT a component of a typical CPU datapath?",
    options: [
      { id: "a", text: "ALU (Arithmetic Logic Unit)" },
      { id: "b", text: "Program Counter (PC)" },
      { id: "c", text: "Cache Controller" },
      { id: "d", text: "Register File" },
    ],
    correctAnswerId: "c",
    explanation: "The cache controller is typically part of the memory system, not the CPU datapath itself. The datapath includes the ALU, PC, and Register File.",
    marks: 1,
  },
  {
    id: "q2",
    type: "mcq" as const,
    questionText: "In MIPS assembly, which instruction is used to load a word from memory?",
    options: [
      { id: "a", text: "lw" },
      { id: "b", text: "sw" },
      { id: "c", text: "li" },
      { id: "d", text: "move" },
    ],
    correctAnswerId: "a",
    explanation: "lw (load word) reads a 32-bit word from memory into a register. sw stores a word to memory. li loads an immediate value.",
    marks: 1,
  },
  {
    id: "q3",
    type: "true_false" as const,
    questionText: "Pipelining increases the throughput of a processor but does not reduce the latency of individual instructions.",
    correctAnswer: true,
    explanation: "True. Pipelining overlaps instruction execution to improve throughput, but the latency (time to complete one instruction) stays roughly the same or increases slightly due to pipeline registers.",
    marks: 1,
  },
] as const;

interface ExamTakeClientProps {
  subjectId: string;
  examId: string;
  mode: "practice" | "simulation";
  shuffleQuestions: boolean;
  showTimer: boolean;
}

export function ExamTakeClient({
  subjectId,
  examId,
  mode,
  shuffleQuestions,
  showTimer,
}: ExamTakeClientProps) {
  const router = useRouter();

  const [questions] = useState(MOCK_QUESTIONS);
  const [currentIndex, setCurrentIndex] = useState(0);
  const [answers, setAnswers] = useState<Record<string, { selectedOptionId: string | null; revealed: boolean; thinkingMs?: number }>>({});
  const [examStartedAt, setExamStartedAt] = useState<string | null>(null);
  const [deadlineAt, setDeadlineAt] = useState<string | null>(null);
  const [sessionStarted, setSessionStarted] = useState(false);

  const timerRef = useRef<number | null>(null);
  const questionShownAtRef = useRef<number | null>(null);

  const currentQuestion = questions[currentIndex];
  const currentAnswer = answers[currentQuestion.id];

  // Initialize exam session
  useEffect(() => {
    if (!sessionStarted) {
      const now = new Date().toISOString();
      const durationMinutes = 120;
      const deadline = new Date(Date.now() + durationMinutes * 60 * 1000).toISOString();
      setExamStartedAt(now);
      setDeadlineAt(deadline);
      setSessionStarted(true);

      db.examSessions.put({
        id: `${subjectId}-${examId}-${Date.now()}`,
        subjectId,
        examRefId: examId,
        mode,
        startedAt: now,
        deadlineAt: deadline,
        pausedAt: undefined,
        totalPausedMs: 0,
        currentQuestionIndex: 0,
        questionOrder: questions.map(q => q.id),
        optionOrderByKey: {},
        answers: {},
        status: "in_progress",
      });
    }
  }, [sessionStarted, subjectId, examId, mode, questions]);

  const remainingMs = deadlineAt ? Math.max(0, new Date(deadlineAt).getTime() - Date.now()) : 0;
  const timeExpired = remainingMs <= 0;

  const formatTime = (ms: number) => {
    const totalSeconds = Math.floor(ms / 1000);
    const minutes = Math.floor(totalSeconds / 60);
    const seconds = totalSeconds % 60;
    return `${minutes.toString().padStart(2, "0")}:${seconds.toString().padStart(2, "0")}`;
  };

  const handleSelectOption = (optionId: string) => {
    if (timeExpired) return;
    if (mode === "simulation" && currentAnswer?.revealed) return;

    const now = Date.now();
    const thinkingMs = questionShownAtRef.current ? now - questionShownAtRef.current : undefined;

    setAnswers(prev => ({
      ...prev,
      [currentQuestion.id]: {
        selectedOptionId: optionId,
        revealed: mode === "practice" ? true : (currentAnswer?.revealed ?? false),
        thinkingMs,
      },
    }));

    if (mode === "practice") {
      setCurrentIndex(i => Math.min(i + 1, questions.length - 1));
      questionShownAtRef.current = null;
    }
  };

  const handleNext = () => {
    if (mode === "simulation" && !currentAnswer?.selectedOptionId) return;
    setCurrentIndex(i => Math.min(i + 1, questions.length - 1));
    questionShownAtRef.current = null;
  };

  const handlePrevious = () => {
    setCurrentIndex(i => Math.max(i - 1, 0));
    questionShownAtRef.current = null;
  };

  const handleFinish = () => {
    const now = new Date().toISOString();
    const totalMarks = questions.reduce((sum, q) => sum + q.marks, 0);
    let correct = 0;
    questions.forEach(q => {
      const a = answers[q.id];
      if (a?.revealed && a.selectedOptionId) {
        if (q.type === "mcq" && a.selectedOptionId === q.correctAnswerId) correct++;
        if (q.type === "true_false") {
          if (a.selectedOptionId === (q.correctAnswer ? "true" : "false")) correct++;
        }
      }
    });

    const result = {
      id: `result-${Date.now()}`,
      subjectId,
      examRefId: examId,
      mode,
      startedAt: examStartedAt || now,
      finishedAt: now,
      totalTimeMs: examStartedAt ? Date.now() - new Date(examStartedAt).getTime() : 0,
      totalThinkingMs: 0,
      score: {
        correct,
        incorrect: questions.length - correct,
        unanswered: 0,
        marksObtained: correct,
        totalMarks,
        percent: totalMarks > 0 ? Math.round((correct / totalMarks) * 100) : 0,
      },
      questionsSnapshot: questions as unknown as unknown[],
      answersSnapshot: answers as unknown as Record<string, unknown>,
      config: { mode, shuffleQuestions, showTimer },
    };

    db.examResults.put(result as unknown as ExamResult);
    db.examSessions.where("examRefId").equals(examId).modify({ status: "completed" });

    if (timerRef.current) window.clearInterval(timerRef.current);

    router.push(`/subjects/${subjectId}/results?resultId=${result.id}`);
  };

  const progressPct = ((currentIndex + 1) / questions.length) * 100;

  if (timeExpired) {
    return (
      <div className="container py-12 text-center">
        <div className="rounded-xl border border-destructive/20 bg-destructive/5 p-8">
          <h1 className="text-2xl font-serif font-bold text-destructive">Time expired</h1>
          <p className="text-muted-foreground mt-2">The examination time has ended.</p>
          <button
            onClick={handleFinish}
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
            Question {currentIndex + 1} of {questions.length}
          </p>
        </div>
        <div className="flex items-center gap-3">
          {showTimer && (
            <div className="rounded-lg border border-border px-3 py-1.5 text-xs font-mono text-foreground">
              {formatTime(remainingMs)}
            </div>
          )}
          <span className="text-xs text-muted-foreground">{mode === "practice" ? "Practice mode" : "Timed exam"}</span>
        </div>
      </header>

      <div className="w-full h-1 bg-muted rounded-full overflow-hidden mb-6">
        <div
          className="h-full bg-primary transition-all duration-300"
          style={{ width: `${progressPct}%` }}
        />
      </div>

      <div className="rounded-xl border border-border bg-card p-6 mb-6 min-h-[500px]">
        <div className="text-sm text-muted-foreground mb-4">
          {currentQuestion.type === "mcq" ? "Multiple Choice" : "True / False"}
        </div>
        <h2 className="text-lg font-serif font-semibold text-foreground mb-4">
          {currentQuestion.questionText}
        </h2>

        <div className="space-y-3">
          {currentQuestion.type === "mcq" ? (
            currentQuestion.options.map((opt) => (
              <button
                key={opt.id}
                onClick={() => handleSelectOption(opt.id)}
                disabled={timeExpired || (mode === "simulation" && currentAnswer?.revealed)}
                className={cn(
                  "w-full text-left rounded-lg border px-4 py-3 text-left transition-colors",
                  currentAnswer?.selectedOptionId === opt.id
                    ? "bg-primary/10 border-primary text-primary"
                    : "border-border text-foreground hover:bg-accent",
                )}
              >
                <span className="font-medium">{opt.id.toUpperCase()}.</span> {opt.text}
              </button>
            ))
          ) : (
            [
              { id: "true", label: "True" },
              { id: "false", label: "False" },
            ].map((opt) => (
              <button
                key={opt.id}
                onClick={() => handleSelectOption(opt.id)}
                disabled={timeExpired || (mode === "simulation" && currentAnswer?.revealed)}
                className={cn(
                  "w-full text-left rounded-lg border px-4 py-3 transition-colors",
                  currentAnswer?.selectedOptionId === opt.id
                    ? "bg-primary/10 border-primary text-primary"
                    : "border-border text-foreground hover:bg-accent",
                )}
              >
                {opt.label}
              </button>
            ))
          )}
        </div>

        {mode === "practice" && currentAnswer?.revealed && currentQuestion.type === "mcq" && (
          <div className="mt-6 p-4 rounded-lg border border-primary/20 bg-primary/5">
            <h4 className="text-sm font-semibold text-primary mb-2">
              {currentAnswer.selectedOptionId === currentQuestion.correctAnswerId ? "Correct ✅" : "Incorrect ❌"}
            </h4>
            <p className="text-sm text-muted-foreground">{currentQuestion.explanation}</p>
          </div>
        )}
      </div>

      <footer className="flex items-center justify-between">
        <button
          onClick={handlePrevious}
          disabled={currentIndex === 0}
          className="rounded-lg border border-border px-4 py-2 text-sm disabled:opacity-50 transition-colors"
        >
          Previous
        </button>

        <div className="text-xs text-muted-foreground">
          {currentAnswer?.selectedOptionId ? "Answered" : "Not answered"}
        </div>

        <div className="flex items-center gap-2">
          {currentIndex === questions.length - 1 ? (
            <button
              onClick={handleFinish}
              disabled={timeExpired}
              className="rounded-lg bg-primary px-4 py-2 text-sm font-medium text-primary-foreground hover:bg-primary/90 transition-colors"
            >
              Submit Exam
            </button>
          ) : (
            <button
              onClick={handleNext}
              disabled={mode === "simulation" && !currentAnswer?.selectedOptionId}
              className="rounded-lg border border-border px-4 py-2 text-sm disabled:opacity-50 transition-colors"
            >
              Next
            </button>
          )}
        </div>
      </footer>
    </div>
  );
}
