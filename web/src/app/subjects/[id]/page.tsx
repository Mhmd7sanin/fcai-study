import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { getSubject, getSubjects } from "@/lib/content";
import { SubjectShell } from "@/features/shell/subject-shell";
import { WorkspaceOverview } from "@/features/workspace/workspace-overview";
import { ComingSoonWorkspace } from "@/features/workspace/coming-soon-workspace";
import { SubjectStudyTime } from "@/features/study-time/subject-study-time";

export function generateStaticParams() {
  return getSubjects().map((s) => ({ id: s.id }));
}

export async function generateMetadata({
  params,
}: {
  params: Promise<{ id: string }>;
}): Promise<Metadata> {
  const { id } = await params;
  const subject = getSubject(id);
  return { title: subject ? subject.shortName : "Subject" };
}

export default async function SubjectPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  const subject = getSubject(id);
  if (!subject) notFound();

  if (subject.status !== "available") {
    return <ComingSoonWorkspace subject={subject} />;
  }

  return (
    <SubjectShell subject={subject}>
      <SubjectStudyTime
        subjectId={subject.id}
        className="mb-3 block text-right text-xs text-muted-foreground"
      />
      <WorkspaceOverview subject={subject} />
    </SubjectShell>
  );
}
