"use client";

import { useState } from "react";
import { MessageSquareWarning } from "lucide-react";
import { cn } from "@/lib/utils";
import { getSubject } from "@/lib/content";
import { ReportIssueDialog } from "./report-issue-dialog";
import type { ReportTarget, VisualizerReportContext } from "@/lib/report-issue";

export interface VisualizerReportControlProps {
  subjectId: string;
  /** Registry id (e.g. "os-cpu-scheduling") or "visualizers-gallery". */
  visualizerId: string;
  title?: string;
  chapterId?: string;
  /** Live player values — captured into the report snapshot on click. */
  stepIndex?: number;
  stepCount?: number;
  stepKind?: string;
  stepTitle?: string;
  speed?: number;
  status?: string;
  className?: string;
}

/**
 * "Report visualizer issue" button. The report target (visualizer id,
 * chapter, current step, speed/status) is snapshotted at click time, so
 * playback continuing behind the dialog cannot change the context.
 */
export function VisualizerReportControl({
  subjectId,
  visualizerId,
  title,
  chapterId,
  stepIndex,
  stepCount,
  stepKind,
  stepTitle,
  speed,
  status,
  className,
}: VisualizerReportControlProps) {
  const [target, setTarget] = useState<ReportTarget | null>(null);

  const open = () => {
    const visualizer: VisualizerReportContext = {
      id: visualizerId,
      title: title ?? visualizerId,
      chapterId,
      stepIndex,
      stepCount,
      stepKind,
      stepTitle,
      speed,
      status,
    };
    setTarget({
      subjectId,
      subjectName: getSubject(subjectId)?.name,
      visualizer,
    });
  };

  return (
    <>
      <button
        type="button"
        onClick={open}
        aria-label={`Report an issue with visualizer ${visualizerId}`}
        title="Report an issue with this visualizer"
        className={cn(
          "inline-flex shrink-0 cursor-pointer items-center gap-1.5 rounded-lg border border-rule bg-surface px-2.5 py-1.5 text-[12px] font-medium text-muted-foreground shadow-sm transition-colors hover:border-rust/50 hover:bg-rust-wash hover:text-rust focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-rust/40",
          className,
        )}
      >
        <MessageSquareWarning className="size-4" aria-hidden="true" />
        Report visualizer issue
      </button>
      <ReportIssueDialog open={target !== null} onClose={() => setTarget(null)} target={target} />
    </>
  );
}
