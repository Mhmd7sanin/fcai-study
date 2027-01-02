import { notFound } from "next/navigation";
import { getExamsIndex, getSubject } from "@/lib/content";
import { examParams } from "@/lib/route-params";
import { SubjectShell } from "@/features/shell/subject-shell";
import { ExamCompanionViewer } from "@/features/exams/exam-companion-viewer";

export function generateStaticParams() {
  return examParams();
}

export default async function ExamCompanionPage({
  params,
}: {
  params: Promise<{ id: string; examId: string }>;
}) {
  const { id, examId } = await params;
  const subject = getSubject(id);
  const exam = getExamsIndex(id)?.exams.find(
    (e) => e.id === examId && (e.group === "midterm" || e.group === "final")
  );
  if (!subject || subject.status !== "available" || !exam) notFound();

  return (
    <SubjectShell subject={subject}>
      <ExamCompanionViewer
        subject={subject}
        examId={exam.id}
        title={exam.title}
        backHref={`/subjects/${subject.id}/exams/${exam.id}/`}
      />
    </SubjectShell>
  );
}
