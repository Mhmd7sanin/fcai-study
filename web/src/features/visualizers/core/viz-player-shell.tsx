"use client";

/**
 * The one player shell every visualizer uses (docs/visualizers/01 §2):
 * operation bar -> stage -> narration -> transport, with an optional
 * side rail (steps / pseudocode / invariants). Pages own the machine
 * and player hook; this shell owns layout + keyboard transport.
 */
import { useEffect, type ReactNode } from "react";
import type { VizPlayer } from "./use-viz-player";
import { TransportBar } from "./transport-bar";
import { NarrationPanel } from "./narration-panel";
import { StepList } from "./step-list";
import { PseudocodePane, type PseudocodeListing } from "./pseudocode-pane";

interface VizPlayerShellProps<S> {
  player: VizPlayer<S>;
  /** Operation input bar (viz-specific controls). */
  opBar: ReactNode;
  /** Renderer stage for the current snapshot. */
  children: ReactNode;
  /** Screen-reader/stage summary + idle text before the first operation. */
  stageLabel: string;
  idleHint: string;
  pseudocode?: PseudocodeListing | null;
  /** Live invariant chips or stats panel (viz-specific). */
  sidePanel?: ReactNode;
  showStepList?: boolean;
  /** Optional report-issue control rendered above the operation bar. */
  reportSlot?: ReactNode;
}

export function VizPlayerShell<S>({
  player,
  opBar,
  children,
  stageLabel,
  idleHint,
  pseudocode,
  sidePanel,
  showStepList = true,
  reportSlot,
}: VizPlayerShellProps<S>) {
  const { current, steps, index, status } = player;

  // Keyboard transport (ignored while typing in form fields).
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      const t = e.target as HTMLElement | null;
      if (t && (t.tagName === "INPUT" || t.tagName === "TEXTAREA" || t.tagName === "SELECT" || t.isContentEditable)) return;
      if (e.key === " ") { e.preventDefault(); player.toggle(); }
      else if (e.key === "ArrowRight") player.next();
      else if (e.key === "ArrowLeft") player.prev();
      else if (e.key === "Home") player.seek(0);
      else if (e.key === "End") player.seek(steps.length - 1);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [player, steps.length]);

  const hasSide = Boolean(sidePanel || pseudocode || (showStepList && steps.length > 0));

  return (
    <div className="space-y-3">
      {reportSlot ? <div className="flex justify-end">{reportSlot}</div> : null}
      {opBar}
      <div className={hasSide ? "grid gap-3 xl:grid-cols-[minmax(0,1fr)_300px]" : undefined}>
        <div className="min-w-0 space-y-3">
          <figure
            className="overflow-x-auto rounded-lg border border-rule bg-surface p-3 shadow-sm sm:p-4"
            role="img"
            aria-label={current ? `${stageLabel} — ${current.narration.title}` : stageLabel}
            data-testid="viz-stage"
          >
            {children}
          </figure>
          <NarrationPanel narration={current?.narration ?? null} idleHint={idleHint} />
          <div className="rounded-lg border border-rule bg-surface px-3 py-2.5 shadow-sm">
            <TransportBar player={player} stepLabel={stageLabel} />
            <p className="mt-1 text-[11px] text-muted-foreground">
              Space play/pause · ←/→ step · Home/End · {status === "ended" ? "press play to watch again" : "scrub the bar to jump anywhere"}
            </p>
          </div>
        </div>
        {hasSide ? (
          <div className="space-y-3">
            {sidePanel}
            <PseudocodePane listing={pseudocode ?? null} activeLines={current?.codeLines ?? []} />
            {showStepList ? <StepList steps={steps} index={index} onSeek={player.seek} /> : null}
          </div>
        ) : null}
      </div>
    </div>
  );
}
