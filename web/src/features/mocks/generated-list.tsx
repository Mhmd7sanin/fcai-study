"use client";

import { useState } from "react";
import { Play, Trash2 } from "lucide-react";
import type { ExamsIndex, Question, Subject } from "@/lib/types";
import type { GeneratedExamRecord } from "@/lib/records";
import { db } from "@/lib/db";
import { useLive } from "@/lib/hooks";
import { deleteGeneratedExam } from "@/lib/attempts";
import { generateMockPaper, idsResolvable } from "@/lib/mocks";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { EmptyState } from "@/components/ui/empty-state";
import { Shuffle } from "lucide-react";
import { formatShortDate } from "@/lib/utils";
import { useStartSession } from "@/features/engine/use-start-session";

function resolvePaper(rec: GeneratedExamRecord, questions: Question[], index: ExamsIndex) {
  const template = index.mockTemplates.find((t) => t.id === rec.templateId);
  if (template && !idsResolvable(rec.questionIds, questions)) {
    const paper = generateMockPaper(
      template,
      questions,
      { kind: rec.scopeKind, id: rec.scopeId },
      rec.seed
    );
    return { ids: paper.questionIds, regenerated: true };
  }
  return { ids: rec.questionIds, regenerated: false };
}

export function GeneratedList({
  subject,
  questions,
  index,
}: {
  subject: Subject;
  questions: Question[];
  index: ExamsIndex;
}) {
  const start = useStartSession();
  const [busyId, setBusyId] = useState<string | null>(null);
  const saved = useLive<GeneratedExamRecord[]>(
    () =>
      db.generatedExams
        .where("subjectId")
        .equals(subject.id)
        .toArray()
        .then((list) => list.sort((a, b) => b.createdAt - a.createdAt)),
    [subject.id]
  );

  if (!saved) return null;
  if (saved.length === 0) {
    return (
      <EmptyState icon={Shuffle} title="No saved papers yet">
        Build a mock above and press “Start simulation”, “Start practice” or “Save paper”. The
        specification (template, seed, scope) is stored in this browser.
      </EmptyState>
    );
  }

  async function launch(rec: GeneratedExamRecord, mode: "simulation" | "practice") {
    setBusyId(rec.id);
    try {
      const { ids } = resolvePaper(rec, questions, index);
      if (ids.length === 0) return;
      await start({
        subjectId: subject.id,
        subjectName: subject.name,
        origin: "generated",
        mode,
        examType: "mock",
        title: `Generated mock · ${rec.templateTitle} · seed ${rec.seed}`,
        instructions: `Seeded paper (${rec.templateTitle}, seed ${rec.seed}, ${rec.scopeLabel}).`,
        questionIds: ids,
        durationMinutes: rec.durationMinutes,
        seed: rec.seed,
        templateId: rec.templateId,
        bankVersion: rec.bankVersion,
        scope: rec.scopeLabel,
      });
    } finally {
      setBusyId(null);
    }
  }

  return (
    <ul className="space-y-3">
      {saved.map((rec) => (
        <li
          key={rec.id}
          className="flex flex-wrap items-center justify-between gap-3 rounded-lg border border-border bg-card shadow-sm px-4 py-3.5"
        >
          <div className="min-w-0">
            <p className="font-medium leading-snug text-ink">
              {rec.templateTitle}{" "}
              <span className="font-mono text-xs font-normal text-muted-foreground">seed {rec.seed}</span>
            </p>
            <p className="mt-0.5 text-xs text-muted-foreground">
              {rec.scopeLabel} · {rec.questionIds.length} questions · {rec.durationMinutes} min ·{" "}
              {formatShortDate(rec.createdAt)}
            </p>
            <p className="mt-1.5 flex flex-wrap gap-1.5">
              <Badge tone="outline">Bank v{rec.bankVersion}</Badge>
              {!idsResolvable(rec.questionIds, questions) && (
                <Badge tone="gold">Bank changed — regenerates from seed</Badge>
              )}
            </p>
          </div>
          <div className="flex flex-wrap items-center gap-2">
            <Button
              size="sm"
              disabled={busyId === rec.id}
              onClick={() => launch(rec, "simulation")}
            >
              <Play className="h-3.5 w-3.5" aria-hidden="true" /> Simulation
            </Button>
            <Button
              size="sm"
              variant="secondary"
              disabled={busyId === rec.id}
              onClick={() => launch(rec, "practice")}
            >
              Practice
            </Button>
            <Button
              size="icon"
              variant="ghost"
              aria-label={`Delete generated paper with seed ${rec.seed}`}
              onClick={() => deleteGeneratedExam(rec.id)}
            >
              <Trash2 className="h-4 w-4" aria-hidden="true" />
            </Button>
          </div>
        </li>
      ))}
    </ul>
  );
}
