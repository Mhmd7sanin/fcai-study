import { notFound } from "next/navigation";
import { getSubject } from "@/lib/content";
import { SubjectShell } from "@/features/shell/subject-shell";
import { PageHeader } from "@/components/ui/page-header";
import { VISUALIZERS, getVisualizer } from "@/features/visualizers/registry";
import { VizLoader } from "@/features/visualizers/viz-loader";

export function generateStaticParams() {
  return VISUALIZERS.map((v) => ({ id: v.subjectId, vizId: v.id }));
}

// Static export: any vizId not in the registry (e.g. a removed visualizer's
// old URL) must render the 404 instead of a dev-only missing-param error.
export const dynamicParams = false;

export default async function VisualizerPage({
  params,
}: {
  params: Promise<{ id: string; vizId: string }>;
}) {
  const { id, vizId } = await params;
  const subject = getSubject(id);
  const viz = getVisualizer(vizId);
  if (!subject || subject.status !== "available" || !viz || viz.subjectId !== id) notFound();
  const chapter = subject.chapters.find((c) => c.id === viz.chapterId);
  return (
    <SubjectShell subject={subject}>
      <PageHeader
        eyebrow={chapter ? `Chapter ${chapter.number} — ${chapter.title}` : "Visualizer"}
        title={viz.title}
        description={viz.blurb}
      />
      <VizLoader vizId={viz.id} />
    </SubjectShell>
  );
}
