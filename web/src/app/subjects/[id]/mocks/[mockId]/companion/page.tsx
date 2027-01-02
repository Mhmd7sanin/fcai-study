import { notFound } from "next/navigation";
import { getExamsIndex, getSubject } from "@/lib/content";
import { mockParams } from "@/lib/route-params";
import { SubjectShell } from "@/features/shell/subject-shell";
import { ExamCompanionViewer } from "@/features/exams/exam-companion-viewer";

export function generateStaticParams() {
  return mockParams();
}

export default async function MockCompanionPage({
  params,
}: {
  params: Promise<{ id: string; mockId: string }>;
}) {
  const { id, mockId } = await params;
  const subject = getSubject(id);
  const exam = getExamsIndex(id)?.exams.find((e) => e.id === mockId && e.group === "mock");
  if (!subject || subject.status !== "available" || !exam) notFound();

  return (
    <SubjectShell subject={subject}>
      <ExamCompanionViewer
        subject={subject}
        examId={exam.id}
        title={exam.title}
        backHref={`/subjects/${subject.id}/mocks/${exam.id}/`}
      />
    </SubjectShell>
  );
}
