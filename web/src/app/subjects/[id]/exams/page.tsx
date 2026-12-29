import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { getSubject } from "@/lib/content";
import { availableSubjects } from "@/lib/route-params";
import { SubjectShell } from "@/features/shell/subject-shell";
import { ExamList } from "@/features/exams/exam-list";

export const metadata: Metadata = { title: "Past papers" };

export function generateStaticParams() {
  return availableSubjects().map((s) => ({ id: s.id }));
}

export default async function ExamsPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  const subject = getSubject(id);
  if (!subject || subject.status !== "available") notFound();
  return (
    <SubjectShell subject={subject}>
      <ExamList subject={subject} />
    </SubjectShell>
  );
}
