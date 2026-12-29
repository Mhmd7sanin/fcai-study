"use client";

import { useEffect, useMemo, useState } from "react";
import { Check, Dices, Play, Save, TriangleAlert } from "lucide-react";
import type { ExamsIndex, Question, Subject } from "@/lib/types";
import type { GeneratedExamRecord } from "@/lib/records";
import { db } from "@/lib/db";
import { useLive } from "@/lib/hooks";
import { saveGeneratedExam } from "@/lib/attempts";
import {
  generateMockPaper,
  scopeLabel,
  type Scope,
  type ScopeKind,
} from "@/lib/mocks";
import { createId, randomSeed } from "@/lib/seed";
import { Button } from "@/components/ui/button";
import { Field, Select, TextInput } from "@/components/ui/form";
import { BlueprintList, type BlueprintItem } from "@/features/exams/exam-setup-parts";
import { useStartSession } from "@/features/engine/use-start-session";

export function MockBuilder({
  subject,
  questions,
  index,
}: {
  subject: Subject;
  questions: Question[];
  index: ExamsIndex;
}) {
  const templates = index.mockTemplates;
  const [templateId, setTemplateId] = useState(templates[0]?.id ?? "");
  const template = templates.find((t) => t.id === templateId) ?? templates[0];
  const [scopeKind, setScopeKind] = useState<ScopeKind>("full");
  const [chapterId, setChapterId] = useState(subject.chapters[0]?.id ?? "");
  const [lectureId, setLectureId] = useState(subject.lectures[0]?.id ?? "");
  // Random seed is picked after mount only: drawing it during render would
  // differ between server and client and break hydration.
  const [seedText, setSeedText] = useState("");
  useEffect(() => {
    setSeedText(String(randomSeed()));
  }, []);
  const parsedSeed = Math.floor(Number(seedText));
  const seed = Number.isFinite(parsedSeed) && parsedSeed > 0 ? parsedSeed : 1;
  const start = useStartSession();

  const scope: Scope = useMemo(() => {
    if (scopeKind === "chapter") return { kind: "chapter", id: chapterId };
    if (scopeKind === "lecture") return { kind: "lecture", id: lectureId };
    return { kind: "full" };
  }, [scopeKind, chapterId, lectureId]);

  const paper = useMemo(
    () => (template ? generateMockPaper(template, questions, scope, seed) : null),
    [template, questions, scope, seed]
  );
  const byId = useMemo(() => new Map(questions.map((q) => [q.id, q])), [questions]);
  const items: BlueprintItem[] = useMemo(
    () =>
      (paper?.slots ?? []).map((slot) => {
        const q = slot.questionId ? byId.get(slot.questionId) : undefined;
        return {
          label: slot.label,
          detail: q ? `${q.chapterId.toUpperCase()} · ${q.marks} marks` : "No matching question",
          fallback: slot.fallback,
        };
      }),
    [paper, byId]
  );

  const label = scopeLabel(subject, scope);
  const saved = useLive<GeneratedExamRecord[]>(
    () => db.generatedExams.where("subjectId").equals(subject.id).toArray(),
    [subject.id]
  );
  const existing = (saved ?? []).find(
    (r) =>
      r.templateId === template?.id &&
      r.seed === seed &&
      r.scopeKind === scope.kind &&
      (r.scopeId ?? "") === (scope.id ?? "")
  );

  function buildRecord(): GeneratedExamRecord | null {
    if (!template || !paper || paper.questionIds.length === 0) return null;
    return {
      id: createId("gen"),
      subjectId: subject.id,
      templateId: template.id,
      templateTitle: template.title,
      seed,
      bankVersion: index.bankVersion,
      scopeKind: scope.kind,
      scopeId: scope.id,
      scopeLabel: label,
      questionIds: paper.questionIds,
      durationMinutes: template.durationMinutes,
      createdAt: Date.now(),
    };
  }

  async function handleSave() {
    if (existing) return;
    const rec = buildRecord();
    if (rec) await saveGeneratedExam(rec);
  }

  async function handleStart(mode: "simulation" | "practice") {
    if (!template || !paper || paper.questionIds.length === 0) return;
    if (!existing) {
      const rec = buildRecord();
      if (rec) await saveGeneratedExam(rec);
    }
    await start({
      subjectId: subject.id,
      subjectName: subject.name,
      origin: "generated",
      mode,
      examType: "mock",
      title: `Generated mock · ${template.title} · seed ${seed}`,
      instructions: `Seeded paper built from the “${template.title}” blueprint with seed ${seed} (${label}).`,
      questionIds: paper.questionIds,
      durationMinutes: template.durationMinutes,
      seed,
      templateId: template.id,
      bankVersion: index.bankVersion,
      scope: label,
    });
  }

  if (!template) return null;

  return (
    <div className="space-y-5">
      <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <Field label="Template" htmlFor="mock-template">
          <Select
            id="mock-template"
            value={template.id}
            onChange={(e) => setTemplateId(e.target.value)}
          >
            {templates.map((t) => (
              <option key={t.id} value={t.id}>
                {t.title} · {t.durationMinutes} min
              </option>
            ))}
          </Select>
        </Field>
        <Field label="Scope" htmlFor="mock-scope">
          <Select
            id="mock-scope"
            value={scopeKind}
            onChange={(e) => setScopeKind(e.target.value as ScopeKind)}
          >
            <option value="full">Full subject</option>
            <option value="chapter">One chapter</option>
            <option value="lecture">One lecture</option>
          </Select>
        </Field>
        {scopeKind === "chapter" && (
          <Field label="Chapter" htmlFor="mock-chapter">
            <Select
              id="mock-chapter"
              value={chapterId}
              onChange={(e) => setChapterId(e.target.value)}
            >
              {subject.chapters.map((c) => (
                <option key={c.id} value={c.id}>
                  {c.number}. {c.title}
                </option>
              ))}
            </Select>
          </Field>
        )}
        {scopeKind === "lecture" && (
          <Field label="Lecture" htmlFor="mock-lecture">
            <Select
              id="mock-lecture"
              value={lectureId}
              onChange={(e) => setLectureId(e.target.value)}
            >
              {subject.lectures.map((l) => (
                <option key={l.id} value={l.id}>
                  {l.title}
                </option>
              ))}
            </Select>
          </Field>
        )}
        <Field label="Seed" htmlFor="mock-seed" hint="Same seed + template + scope = same paper.">
          <div className="flex gap-2">
            <TextInput
              id="mock-seed"
              type="number"
              inputMode="numeric"
              min={1}
              max={999999}
              value={seedText}
              onChange={(e) => setSeedText(e.target.value)}
            />
            <Button
              variant="secondary"
              size="icon"
              aria-label="Pick a random seed"
              onClick={() => setSeedText(String(randomSeed()))}
            >
              <Dices className="h-4 w-4" aria-hidden="true" />
            </Button>
          </div>
        </Field>
      </div>

      {paper && (
        <div className="rounded-lg border border-border bg-card shadow-sm p-4">
          <div className="flex flex-wrap items-baseline justify-between gap-2">
            <p className="text-sm font-medium text-ink">
              {label} · {paper.questionIds.length} questions · {paper.totalMarks} marks ·{" "}
              {template.durationMinutes} minutes
            </p>
            <p className="text-xs text-muted-foreground">
              {template.title} · seed {seed} · bank v{index.bankVersion}
            </p>
          </div>
          {paper.missingSlots > 0 && (
            <p className="mt-2 flex items-center gap-1.5 text-xs text-rust">
              <TriangleAlert className="h-3.5 w-3.5" aria-hidden="true" />
              {paper.missingSlots} slot{paper.missingSlots === 1 ? "" : "s"} could not be filled from
              this scope — pick a wider scope or another seed.
            </p>
          )}
          <BlueprintList items={items} />
        </div>
      )}

      <div className="flex flex-wrap items-center gap-2.5">
        <Button
          onClick={() => handleStart("simulation")}
          disabled={!paper || paper.questionIds.length === 0}
        >
          <Play className="h-4 w-4" aria-hidden="true" /> Start simulation (
          {template.durationMinutes} min)
        </Button>
        <Button
          variant="secondary"
          onClick={() => handleStart("practice")}
          disabled={!paper || paper.questionIds.length === 0}
        >
          Start practice
        </Button>
        <Button variant="outline" onClick={handleSave} disabled={Boolean(existing)}>
          {existing ? (
            <>
              <Check className="h-4 w-4" aria-hidden="true" /> Saved
            </>
          ) : (
            <>
              <Save className="h-4 w-4" aria-hidden="true" /> Save paper
            </>
          )}
        </Button>
        <p className="basis-full text-xs leading-relaxed text-muted-foreground">
          {template.description} Starting a mock stores its specification (template, seed, scope)
          in this browser; it never changes the question bank.
        </p>
      </div>
    </div>
  );
}
