"use client";

/**
 * Per-visualizer code splitting: each visualizer page (with its machine,
 * renderer and Motion) loads as its own chunk only when its route is
 * visited. Home/exam bundles never pay for the visualizer engine.
 */
import dynamic from "next/dynamic";

const loading = () => (
  <div className="rounded-lg border border-rule bg-surface p-8 text-center text-sm text-muted-foreground shadow-sm">
    Loading visualizer…
  </div>
);

const SchedulingPage = dynamic(
  () => import("./subjects/os/cpu-scheduling/scheduling-page").then((m) => m.SchedulingPage),
  { loading },
);
const PagingPage = dynamic(
  () => import("./subjects/os/paging/paging-page").then((m) => m.PagingPage),
  { loading },
);
const ProcessStatesPage = dynamic(
  () => import("./subjects/os/process-states/process-states-page").then((m) => m.ProcessStatesPage),
  { loading },
);
const CachePage = dynamic(
  () => import("./subjects/coa/cache/cache-page").then((m) => m.CachePage),
  { loading },
);
const PipelinePage = dynamic(
  () => import("./subjects/coa/pipeline/pipeline-page").then((m) => m.PipelinePage),
  { loading },
);

export function VizLoader({ vizId }: { vizId: string }) {
  switch (vizId) {
    case "os-cpu-scheduling": return <SchedulingPage />;
    case "os-paging": return <PagingPage />;
    case "os-process-states": return <ProcessStatesPage />;
    case "coa-cache": return <CachePage />;
    case "coa-pipeline": return <PipelinePage />;
    default: return null;
  }
}
