import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { getSubject } from "@/lib/content";
import { availableSubjects } from "@/lib/route-params";
import { SubjectShell } from "@/features/shell/subject-shell";
import { MocksPage } from "@/features/mocks/mocks-page";

export const metadata: Metadata = { title: "Mocks" };

export function generateStaticParams() {
  return availableSubjects().map((s) => ({ id: s.id }));
}

export default async function MocksRoutePage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  const subject = getSubject(id);
  if (!subject || subject.status !== "available") notFound();
  return (
    <SubjectShell subject={subject}>
      <MocksPage subject={subject} />
    </SubjectShell>
  );
}
