"use client";

/**
 * Timeline stage: proportional lanes (Gantt charts, pipeline waves,
 * fault timelines). Segments glide via left/width animation — the same
 * visual language as the existing `gantt` markdown fence.
 */
import { motion } from "motion/react";
import { cn } from "@/lib/utils";
import { toneClasses } from "../color-roles";
import type { RendererCommonProps, TimelineSnapshot } from "./renderer.types";

interface TimelineRendererProps extends RendererCommonProps {
  snapshot: TimelineSnapshot;
  /** Smallest labeled tick unit on the axis (default 1). */
  tickStep?: number;
}

export function TimelineRenderer({ snapshot, highlight, pivotId, instant, tickStep = 1 }: TimelineRendererProps) {
  const { lanes, axisMax, cursor } = snapshot;
  const hl = new Set(highlight);
  const ticks: number[] = [];
  for (let t = 0; t <= axisMax; t += tickStep) ticks.push(t);
  if (ticks[ticks.length - 1] !== axisMax) ticks.push(axisMax);
  const trans = instant ? { duration: 0 } : { duration: 0.45, ease: "easeInOut" as const };
  const pct = (v: number) => `${axisMax > 0 ? (v / axisMax) * 100 : 0}%`;

  return (
    <div data-testid="viz-timeline" className="min-w-[520px]">
      <div className="flex">
        <div className="w-28 shrink-0" />
        <div className="relative h-5 flex-1" aria-hidden="true">
          {ticks.map((t) => (
            <span key={t} className="absolute -translate-x-1/2 text-[10px] text-muted-foreground tabular-nums" style={{ left: pct(t) }}>
              {t}
            </span>
          ))}
        </div>
      </div>
      <div className="space-y-1.5">
        {lanes.map((lane) => (
          <div key={lane.id} className="flex items-center gap-0">
            <div className="w-28 shrink-0 pr-2 text-right text-xs font-semibold text-foreground">{lane.label}</div>
            <div className="relative h-9 flex-1 rounded-md bg-muted/60">
              {cursor !== undefined ? (
                <div className="absolute inset-y-0 w-0.5 bg-navy/70" style={{ left: pct(Math.min(cursor, axisMax)) }} aria-hidden="true" />
              ) : null}
              {lane.segments.map((seg) => {
                const isActive = hl.has(seg.id);
                const isPivot = pivotId === seg.id;
                const isContextSwitch = seg.variant === "context-switch";
                return (
                  <motion.div
                    key={seg.id}
                    data-segment-id={seg.id}
                    data-segment-variant={seg.variant}
                    initial={{ opacity: 0 }}
                    animate={{ left: pct(seg.start), width: pct(Math.max(seg.end - seg.start, 0)), opacity: 1 }}
                    style={isContextSwitch ? {
                      backgroundImage: "repeating-linear-gradient(135deg, rgba(255,255,255,.26) 0 2px, transparent 2px 8px)",
                    } : undefined}
                    transition={trans}
                    className={cn(
                      "absolute inset-y-0.5 flex items-center justify-center overflow-hidden rounded whitespace-nowrap",
                      isContextSwitch
                        ? "border-2 border-white/90 bg-zinc-900 text-[8px] font-black tracking-[-0.04em] text-white shadow-inner"
                        : cn("text-[11px] font-semibold", toneClasses(seg.tone)),
                      isActive && "ring-2 ring-white ring-inset brightness-110",
                      isPivot && "-outline-offset-2 outline-2 outline-dashed outline-rust",
                    )}
                    title={isContextSwitch
                      ? `Context switch overhead (${seg.start}–${seg.end})`
                      : `${seg.label} (${seg.start}–${seg.end})`}
                  >
                    <span className={isContextSwitch ? "truncate" : "px-1 truncate"}>{seg.label}</span>
                  </motion.div>
                );
              })}
              {lane.segments.length === 0 ? (
                <span className="absolute inset-0 flex items-center justify-center text-[11px] text-muted-foreground">—</span>
              ) : null}
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
