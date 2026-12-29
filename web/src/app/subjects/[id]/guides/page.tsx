import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { getSubject } from "@/lib/content";
import { availableSubjects } from "@/lib/route-params";
import { SubjectShell } from "@/features/shell/subject-shell";
import { GuidesIndex } from "@/features/guides/guides-index";

export const metadata: Metadata = { title: "Visual Study Guides" };

export function generateStaticParams() {
  return availableSubjects().map((s) => ({ id: s.id }));
}

export default async function GuidesPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  const subject = getSubject(id);
  if (!subject || subject.status !== "available") notFound();
  return (
    <SubjectShell subject={subject}>
      <GuidesIndex subject={subject} />
    </SubjectShell>
  );
}
