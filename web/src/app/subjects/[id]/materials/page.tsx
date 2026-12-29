import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { getMaterialsIndex, getSubject } from "@/lib/content";
import { availableSubjects } from "@/lib/route-params";
import { SubjectShell } from "@/features/shell/subject-shell";
import { MaterialsIndex } from "@/features/materials/materials-index";

export const metadata: Metadata = { title: "Original Materials" };

export function generateStaticParams() {
  return availableSubjects().map((s) => ({ id: s.id }));
}

export default async function MaterialsPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  const subject = getSubject(id);
  if (!subject || subject.status !== "available" || !getMaterialsIndex(id)) notFound();
  return (
    <SubjectShell subject={subject}>
      <MaterialsIndex subject={subject} />
    </SubjectShell>
  );
}
