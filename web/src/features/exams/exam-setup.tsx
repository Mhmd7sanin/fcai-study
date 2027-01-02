"use client";

import { useState } from "react";
import Link from "next/link";
import { ArrowLeft, Eye, FileText, Pause, Play, RotateCcw } from "lucide-react";
import type { Question, Subject } from "@/lib/types";
import type { ExamSession, ResultRecord } from "@/lib/records";
import { db } from "@/lib/db";
import { useLive } from "@/lib/hooks";
import { discardSession, findActiveSession } from "@/lib/attempts";
import { PageHeader } from "@/components/ui/page-header";
import { Badge } from "@/components/ui/badge";
import { Button, buttonVariants } from "@/components/ui/button";
import { Dialog } from "@/components/ui/dialog";
import { cn } from "@/lib/utils";
import { useStartSession } from "@/features/engine/use-start-session";
import { AttemptHistory, BlueprintList, ModeOption, type BlueprintItem } from "./exam-setup-parts";
import { examCompanionViewUrl } from "./exam-companion-url";

export interface SetupExam {
  id: string;
  origin: "historical" | "mock";
  title: string;
  examType: "midterm" | "final" | "mock";
  groupLabel: string;
  dateLabel?: string;
  durationMinutes: number;
  instructions?: string;
  sourceNote?: string;
  materialId?: string;
  seed?: number;
  templateId?: string;
  templateTitle?: string;
  bankVersion?: number;
  scope?: string;
}

const TYPE_ORDER = ["mcq", "msq", "true_false", "essay"] as const;
const TYPE_SHORT: Record<string, string> = { mcq: "MCQ", msq: "MSQ", true_false: "T/F", essay: "written" };

export function ExamSetup({
  subject,
  setup,
  questions,
  blueprint,
}: {
  subject: Subject;
  setup: SetupExam;
  questions: Question[];
  blueprint?: BlueprintItem[];
}) {
  const base = `/subjects/${subject.id}`;
  const backHref = setup.origin === "mock" ? `${base}/mocks/` : `${base}/exams/`;
  const [mode, setMode] = useState<"simulation" | "practice">("simulation");
  const [confirmRestart, setConfirmRestart] = useState(false);
  const [busy, setBusy] = useState(false);
  const start = useStartSession();

  const active = useLive<ExamSession | undefined>(
    () => findActiveSession(subject.id, { examId: setup.id, mode, seed: setup.seed }),
    [subject.id, setup.id, mode, setup.seed]
  );
  const history = useLive<ResultRecord[]>(
    () =>
      db.results
        .where("subjectId")
        .equals(subject.id)
        .toArray()
        .then((list) =>
          list
            .filter((r) => r.examId === setup.id && (setup.seed == null || r.seed === setup.seed))
            .sort((a, b) => b.completedAt - a.completedAt)
            .slice(0, 6)
        ),
    [subject.id, setup.id, setup.seed]
  );

  const totalMarks = questions.reduce((s, q) => s + q.marks, 0);
  const answered = active
    ? active.questionIds.filter((id) => {
        const a = active.answers[id];
        return Boolean(a && (a.selectedOptionIds.length > 0 || (a.essayText ?? "").trim() || a.checked));
      }).length
    : 0;

  async function begin() {
    setBusy(true);
    try {
      await start({
        subjectId: subject.id,
        subjectName: subject.name,
        examId: setup.id,
        origin: setup.origin,
        mode,
        examType: setup.examType,
        title: setup.title,
        instructions: setup.instructions,
        questionIds: questions.map((q) => q.id),
        durationMinutes: setup.durationMinutes,
        seed: setup.seed,
        templateId: setup.templateId,
        bankVersion: setup.bankVersion,
        scope: setup.scope,
      });
    } finally {
      setBusy(false);
    }
  }

  async function restart() {
    if (active) await discardSession(active.id);
    setConfirmRestart(false);
    await begin();
  }

  return (
    <div>
      <Link
        href={backHref}
        className="mb-4 inline-flex items-center gap-1.5 text-[13px] font-medium text-muted-foreground transition-colors hover:text-ink"
      >
        <ArrowLeft className="h-3.5 w-3.5" aria-hidden="true" />
        {setup.origin === "mock" ? "Mocks" : "Exams"}
      </Link>
      <PageHeader
        eyebrow={`${setup.groupLabel}${setup.dateLabel ? ` · ${setup.dateLabel}` : ""}`}
        title={setup.title}
        description={setup.instructions}
      />

      <div className="grid gap-8 lg:grid-cols-[minmax(0,1fr)_300px]">
        <div className="min-w-0 space-y-8">
          <section aria-labelledby="mode-heading">
            <h2 id="mode-heading" className="font-serif text-xl text-ink">
              Choose how to take it
            </h2>
            <div className="mt-3 grid gap-3 sm:grid-cols-2">
              <ModeOption
                name="exam-mode"
                checked={mode === "simulation"}
                onChange={() => setMode("simulation")}
                title="Exam simulation"
                badge={`${setup.durationMinutes} min`}
              >
                One question at a time with a countdown. No feedback until you submit, then full
                explanations and timing.
              </ModeOption>
              <ModeOption
                name="exam-mode"
                checked={mode === "practice"}
                onChange={() => setMode("practice")}
                title="Practice mode"
                badge="Untimed"
              >
                Check each answer as you go and reveal essay model answers immediately. Elapsed
                time is still recorded.
              </ModeOption>
            </div>
          </section>

          {active && (
            <section
              aria-label="Attempt in progress"
              className="rounded-lg border border-navy/25 bg-navy-wash/60 p-4"
            >
              <p className="flex flex-wrap items-center gap-2 text-sm font-medium text-ink">
                <Pause className="h-4 w-4 text-navy" aria-hidden="true" />
                {active.status === "paused" ? "Paused attempt" : "Attempt in progress"} ·{" "}
                {answered} of {active.questionIds.length} answered
              </p>
              <p className="mt-1 text-[13px] text-ink-soft">
                Your answers and timing are saved. Resume exactly where you stopped, or discard it
                and start fresh.
              </p>
              <div className="mt-3 flex flex-wrap gap-2">
                <Link
                  href={`/take/?session=${encodeURIComponent(active.id)}`}
                  className={buttonVariants({ size: "sm" })}
                >
                  <Play className="h-3.5 w-3.5" aria-hidden="true" /> Resume attempt
                </Link>
                <Button size="sm" variant="secondary" onClick={() => setConfirmRestart(true)}>
                  <RotateCcw className="h-3.5 w-3.5" aria-hidden="true" /> Start over
                </Button>
              </div>
            </section>
          )}

          {!active && (
            <div className="flex flex-wrap items-center gap-3">
              <Button size="lg" onClick={begin} disabled={busy || questions.length === 0}>
                <Play className="h-4 w-4" aria-hidden="true" />
                {mode === "simulation" ? "Start simulation" : "Start practice"}
              </Button>
              <p className="text-xs text-muted-foreground">
                The timer starts only after you press start.
              </p>
            </div>
          )}

          {blueprint && blueprint.length > 0 && (
            <section aria-labelledby="blueprint-heading">
              <h2 id="blueprint-heading" className="font-serif text-xl text-ink">
                Paper blueprint
              </h2>
              <p className="mt-1 text-[13px] text-ink-soft">
                Built from the {setup.templateTitle ?? setup.templateId ?? "exam"} blueprint
                {setup.seed != null ? ` with seed ${setup.seed}` : ""}. The same seed always
                reproduces this paper.
              </p>
              <BlueprintList items={blueprint} />
            </section>
          )}
        </div>

        <aside className="space-y-4">
          <div className="rounded-lg border border-border bg-card shadow-sm p-4 text-sm">
            <h2 className="text-[11px] font-semibold uppercase tracking-[0.14em] text-muted-foreground">
              Paper facts
            </h2>
            <dl className="mt-3 space-y-2.5">
              <div className="flex justify-between gap-3">
                <dt className="text-ink-soft">Questions</dt>
                <dd className="font-medium text-ink">{questions.length}</dd>
              </div>
              <div className="flex justify-between gap-3">
                <dt className="text-ink-soft">Total marks</dt>
                <dd className="font-medium text-ink">{totalMarks}</dd>
              </div>
              <div className="flex justify-between gap-3">
                <dt className="text-ink-soft">Simulation length</dt>
                <dd className="font-medium text-ink">{setup.durationMinutes} min</dd>
              </div>
              <div className="flex justify-between gap-3">
                <dt className="text-ink-soft">Question mix</dt>
                <dd className="text-right font-medium text-ink">
                  {TYPE_ORDER.map((t) => {
                    const n = questions.filter((q) => q.type === t).length;
                    return n > 0 ? `${n} ${TYPE_SHORT[t]}` : null;
                  })
                    .filter(Boolean)
                    .join(" · ")}
                </dd>
              </div>
            </dl>
            <div
              className={cn(
                "mt-3.5 grid gap-2 border-t border-rule pt-3",
                setup.materialId ? "grid-cols-2" : "grid-cols-1"
              )}
            >
              {setup.materialId && (
                <Link
                  href={`${base}/materials/${setup.materialId}/`}
                  className={cn(
                    buttonVariants({ variant: "secondary", size: "sm" }),
                    "h-auto min-h-7 min-w-0 justify-center py-1 whitespace-normal text-center leading-snug"
                  )}
                >
                  <FileText className="h-3.5 w-3.5" aria-hidden="true" /> View original paper
                </Link>
              )}
              <Link
                href={examCompanionViewUrl(
                  subject.id,
                  setup.origin === "mock" ? "mocks" : "exams",
                  setup.id
                )}
                aria-describedby="exam-companion-description"
                className={cn(
                  buttonVariants({ variant: "secondary", size: "sm" }),
                  "h-auto min-h-7 min-w-0 justify-center py-1 whitespace-normal text-center leading-snug"
                )}
              >
                <Eye className="h-3.5 w-3.5 shrink-0" aria-hidden="true" />
                View questions &amp; answers
              </Link>
            </div>
            <span id="exam-companion-description" className="sr-only">
              Includes model answers and full explanations.
            </span>
            {setup.sourceNote && (
              <p className="mt-3 text-xs leading-relaxed text-muted-foreground">{setup.sourceNote}</p>
            )}
            {setup.origin === "mock" && (
              <p className="mt-2 flex flex-wrap gap-1.5">
                <Badge tone="gold">Generated</Badge>
                <Badge tone="outline">Seed {setup.seed}</Badge>
                {setup.bankVersion && <Badge tone="outline">Bank v{setup.bankVersion}</Badge>}
              </p>
            )}
          </div>
        </aside>
      </div>

      <section aria-labelledby="history-heading" className="mt-10">
        <h2 id="history-heading" className="font-serif text-xl text-ink">
          Your attempts on this paper
        </h2>
        <div className="mt-3">
          <AttemptHistory history={history} />
        </div>
      </section>

      <Dialog
        open={confirmRestart}
        onClose={() => setConfirmRestart(false)}
        title="Start over?"
        description="The paused attempt and its recorded answers will be deleted. Completed attempts are never touched."
        size="sm"
        footer={
          <>
            <Button variant="secondary" size="sm" onClick={() => setConfirmRestart(false)}>
              Keep it
            </Button>
            <Button variant="danger" size="sm" onClick={restart}>
              Discard &amp; start over
            </Button>
          </>
        }
      />
    </div>
  );
}
