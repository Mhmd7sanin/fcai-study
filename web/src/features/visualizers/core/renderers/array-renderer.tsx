"use client";

/**
 * One-row array/queue stage (ready queues, buffers, register rows).
 * Head element gets a "head" caret so queue direction is never ambiguous.
 */
import { motion } from "motion/react";
import { cn } from "@/lib/utils";
import { ROLE_CLASSES, toneClasses } from "../color-roles";
import type { GridCellDatum, RendererCommonProps } from "./renderer.types";

interface ArrayRendererProps extends RendererCommonProps {
  cells: readonly GridCellDatum[];
  headId?: string;
  headLabel?: string;
}

export function ArrayRenderer({ cells, highlight, pivotId, instant, headId, headLabel = "head" }: ArrayRendererProps) {
  const hl = new Set(highlight);
  return (
    <div data-testid="viz-array" role="group" aria-label="Array" className="min-w-[420px]">
      <div className="flex gap-1.5 overflow-x-auto pb-1">
        {cells.map((cell, i) => {
          const isActive = hl.has(cell.id);
          const isPivot = pivotId === cell.id;
          const isHead = headId === cell.id;
          return (
            <motion.div
              key={cell.id}
              data-array-cell={cell.id}
              initial={{ opacity: 0, y: 4 }}
              animate={{ opacity: cell.dimmed ? 0.45 : 1, y: 0 }}
              transition={instant ? { duration: 0 } : { duration: 0.3 }}
              className="flex min-w-16 flex-1 flex-col items-center"
            >
              <span className={cn("h-4 text-[10px] font-bold text-navy", !isHead && "invisible")} aria-hidden={!isHead}>
                {isHead ? `▼ ${headLabel}` : "·"}
              </span>
              <div
                className={cn(
                  "flex w-full flex-col items-center justify-center rounded-md border px-1 py-2 text-center",
                  toneClasses(cell.tone ?? "plain", true),
                  isActive && ROLE_CLASSES.active,
                  isPivot && ROLE_CLASSES.pivot,
                )}
              >
                <span className="text-[13px] leading-tight font-semibold">{cell.label}</span>
                {cell.sublabel ? <span className="text-[11px] leading-tight opacity-80">{cell.sublabel}</span> : null}
              </div>
              <span className="mt-0.5 text-[10px] text-muted-foreground tabular-nums">[{i}]</span>
            </motion.div>
          );
        })}
        {cells.length === 0 ? (
          <p className="py-3 text-sm text-muted-foreground">(empty)</p>
        ) : null}
      </div>
    </div>
  );
}
