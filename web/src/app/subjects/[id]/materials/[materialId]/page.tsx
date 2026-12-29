import { notFound } from "next/navigation";
import { getMaterialsIndex, getSubject } from "@/lib/content";
import { materialParams } from "@/lib/route-params";
import { SubjectShell } from "@/features/shell/subject-shell";
import { MaterialViewer } from "@/features/materials/material-viewer";

export function generateStaticParams() {
  return materialParams();
}

export default async function MaterialPage({
  params,
}: {
  params: Promise<{ id: string; materialId: string }>;
}) {
  const { id, materialId } = await params;
  const subject = getSubject(id);
  const material = getMaterialsIndex(id)?.materials.find((m) => m.id === materialId);
  if (!subject || subject.status !== "available" || !material) notFound();
  return (
    <SubjectShell subject={subject}>
      <MaterialViewer subject={subject} material={material} />
    </SubjectShell>
  );
}
