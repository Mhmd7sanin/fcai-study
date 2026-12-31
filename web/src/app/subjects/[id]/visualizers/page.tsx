import { notFound } from "next/navigation";
import { getSubject } from "@/lib/content";
import { availableSubjects } from "@/lib/route-params";
import { SubjectShell } from "@/features/shell/subject-shell";
import { PageHeader } from "@/components/ui/page-header";
import { VisualizerGallery } from "@/features/visualizers/visualizer-gallery";
import { VisualizerReportControl } from "@/components/report/visualizer-report-control";

export function generateStaticParams() {
  return availableSubjects().map((s) => ({ id: s.id }));
}

export default async function VisualizersPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  const subject = getSubject(id);
  if (!subject || subject.status !== "available") notFound();
  return (
    <SubjectShell subject={subject}>
      <PageHeader
        eyebrow="Interactive"
        title="Visualizers"
        description="Watch the process run — one narrated step at a time. Pick an operation, press play, and scrub back over any moment you want to re-study."
        actions={
          <VisualizerReportControl
            subjectId={subject.id}
            visualizerId="visualizers-gallery"
            title="Visualizers gallery"
          />
        }
      />
      <VisualizerGallery subject={subject} />
    </SubjectShell>
  );
}
