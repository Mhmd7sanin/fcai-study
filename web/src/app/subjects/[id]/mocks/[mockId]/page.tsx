import { notFound } from "next/navigation";
import { getBank, getExamsIndex, getSubject, orderQuestions } from "@/lib/content";
import { mockParams } from "@/lib/route-params";
import { generateMockPaper } from "@/lib/mocks";
import { SubjectShell } from "@/features/shell/subject-shell";
import { ExamSetup, type SetupExam } from "@/features/exams/exam-setup";
import type { BlueprintItem } from "@/features/exams/exam-setup-parts";

export function generateStaticParams() {
  return mockParams();
}

export default async function MockSetupPage({
  params,
}: {
  params: Promise<{ id: string; mockId: string }>;
}) {
  const { id, mockId } = await params;
  const subject = getSubject(id);
  const index = getExamsIndex(id);
  const exam = index?.exams.find((e) => e.id === mockId && e.group === "mock");
  if (!subject || subject.status !== "available" || !index || !exam) notFound();

  const all = getBank(id)?.questions ?? [];
  const template = index.mockTemplates.find((t) => t.id === exam.templateId);
  if (!template || exam.seed == null) notFound();

  const paper = generateMockPaper(template, all, { kind: "full" }, exam.seed);
  const questions = orderQuestions(all, paper.questionIds);
  const byId = new Map(all.map((q) => [q.id, q]));
  const blueprint: BlueprintItem[] = paper.slots.map((slot) => {
    const q = slot.questionId ? byId.get(slot.questionId) : undefined;
    return {
      label: slot.label,
      detail: q
        ? `${q.chapterId.toUpperCase()} · ${q.marks} marks · ${q.id}`
        : "No matching question in the bank",
      fallback: slot.fallback,
    };
  });

  const setup: SetupExam = {
    id: exam.id,
    origin: "mock",
    title: exam.title,
    examType: "mock",
    groupLabel: "Mock exam",
    dateLabel: exam.dateLabel,
    durationMinutes: exam.durationMinutes,
    instructions:
      exam.instructions ??
      `Generated from the “${template.title}” blueprint with seed ${exam.seed}. Treat it as a real paper: books closed, no feedback until you submit.`,
    sourceNote: `Seeded paper — same seed, template and bank version always reproduce this paper.`,
    seed: exam.seed,
    templateId: template.id,
    templateTitle: template.title,
    bankVersion: index.bankVersion,
    scope: "Full subject",
  };

  return (
    <SubjectShell subject={subject}>
      <ExamSetup
        subject={subject}
        setup={setup}
        questions={questions}
        blueprint={blueprint}
      />
    </SubjectShell>
  );
}
