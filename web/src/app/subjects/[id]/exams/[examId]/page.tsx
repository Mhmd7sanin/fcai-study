import { notFound } from "next/navigation";
import { getBank, getExamsIndex, getSubject, orderQuestions } from "@/lib/content";
import { examParams } from "@/lib/route-params";
import { SubjectShell } from "@/features/shell/subject-shell";
import { ExamSetup, type SetupExam } from "@/features/exams/exam-setup";

export function generateStaticParams() {
  return examParams();
}

export default async function ExamSetupPage({
  params,
}: {
  params: Promise<{ id: string; examId: string }>;
}) {
  const { id, examId } = await params;
  const subject = getSubject(id);
  const index = getExamsIndex(id);
  const exam = index?.exams.find(
    (e) => e.id === examId && (e.group === "midterm" || e.group === "final")
  );
  if (!subject || subject.status !== "available" || !exam) notFound();

  const questions = orderQuestions(getBank(id)?.questions ?? [], exam.questionIds);
  const setup: SetupExam = {
    id: exam.id,
    origin: "historical",
    title: exam.title,
    examType: exam.group,
    groupLabel: exam.group === "midterm" ? "Midterm" : "Final",
    dateLabel: exam.dateLabel,
    durationMinutes: exam.durationMinutes,
    instructions: exam.instructions,
    sourceNote: exam.sourceNote,
    materialId: exam.materialId,
  };

  return (
    <SubjectShell subject={subject}>
      <ExamSetup subject={subject} setup={setup} questions={questions} />
    </SubjectShell>
  );
}
