import { notFound } from "next/navigation";
import { getGuidesIndex, getSubject } from "@/lib/content";
import { guideParams } from "@/lib/route-params";
import { SubjectShell } from "@/features/shell/subject-shell";
import { GuideViewer } from "@/features/guides/guide-viewer";

export function generateStaticParams() {
  return guideParams();
}

export default async function GuidePage({
  params,
}: {
  params: Promise<{ id: string; guideId: string }>;
}) {
  const { id, guideId } = await params;
  const subject = getSubject(id);
  const guide = getGuidesIndex(id)?.guides.find((g) => g.id === guideId);
  if (!subject || subject.status !== "available" || !guide) notFound();
  return (
    <SubjectShell subject={subject}>
      <GuideViewer subject={subject} guide={guide} />
    </SubjectShell>
  );
}
