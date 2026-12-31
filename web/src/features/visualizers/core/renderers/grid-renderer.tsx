"use client";

/**
 * Grid stage: cache sets, page tables, frame pools, memory blocks.
 * Cells are keyed by stable machine ids; highlight/pivot map to the
 * shared semantic roles (active ring / dashed pivot ring).
 */
import { motion } from "motion/react";
import { cn } from "@/lib/utils";
import { ROLE_CLASSES, toneClasses } from "../color-roles";
import type { GridSnapshot, RendererCommonProps } from "./renderer.types";

interface GridRendererProps extends RendererCommonProps {
  snapshot: GridSnapshot;
}

export function GridRenderer({ snapshot, highlight, pivotId, instant }: GridRendererProps) {
  const hl = new Set(highlight);
  return (
    <div className="overflow-x-auto pb-1">
    <div
      className="grid gap-1.5"
      style={{ gridTemplateColumns: `repeat(${Math.max(snapshot.columns, 1)}, minmax(84px,1fr))` }}
      data-testid="viz-grid"
      role="group"
      aria-label="Grid"
    >
      {snapshot.cells.map((cell) => {
        const isActive = hl.has(cell.id);
        const isPivot = pivotId === cell.id;
        return (
          <motion.div
            key={cell.id}
            data-cell-id={cell.id}
            initial={{ opacity: 0, scale: 0.96 }}
            animate={{ opacity: cell.dimmed ? 0.45 : 1, scale: 1 }}
            transition={instant ? { duration: 0 } : { duration: 0.3 }}
            className={cn(
              "relative flex min-h-12 flex-col items-center justify-center rounded-md border px-1 py-1.5 text-center",
              toneClasses(cell.tone ?? "plain", true),
              isActive && ROLE_CLASSES.active,
              isPivot && ROLE_CLASSES.pivot,
            )}
          >
            {cell.badge ? (
              <span className="absolute -top-1.5 -right-1.5 flex size-4 items-center justify-center rounded-full bg-navy text-[10px] font-bold text-white">
                {cell.badge}
              </span>
            ) : null}
            <span className="text-[13px] leading-tight font-semibold">{cell.label}</span>
            {cell.sublabel ? <span className="text-[11px] leading-tight opacity-80">{cell.sublabel}</span> : null}
          </motion.div>
        );
      })}
    </div>
    </div>
  );
}
