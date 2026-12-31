"use client";

/** Stage composition for the paging visualizer: split chip + page table + frames + TLB grids. */
import { GridRenderer } from "../../../core/renderers/grid-renderer";
import type { GridSnapshot } from "../../../core/renderers/renderer.types";
import type { LastTranslation } from "./paging-machine";

interface PagingStageProps {
  page: number;
  offset: number;
  bits: number;
  pageSize: number;
  last: LastTranslation | null;
  pageCells: GridSnapshot;
  frameCells: GridSnapshot;
  tlbCells: GridSnapshot;
  highlight: readonly string[];
  pivotId?: string;
}

export function PagingStage(p: PagingStageProps) {
  return (
    <div className="space-y-3">
      <div className="flex flex-wrap items-center gap-2" aria-label="Address split">
        <span className="rounded-md border border-navy/40 bg-navy-wash px-2.5 py-1.5 font-mono text-sm font-bold" data-testid="addr-page">
          page {p.page}
        </span>
        <span className="text-muted-foreground" aria-hidden="true">|</span>
        <span className="rounded-md border border-rule bg-surface px-2.5 py-1.5 font-mono text-sm" data-testid="addr-offset">
          offset {p.offset}
        </span>
        <span className="text-xs text-muted-foreground">({p.bits} offset bits for {p.pageSize}-byte pages)</span>
        {p.last ? (
          <span className={`rounded-md px-2.5 py-1.5 text-sm font-semibold ${p.last.physical === null ? "bg-rust-wash text-rust" : "bg-moss-wash text-moss"}`}>
            {p.last.physical === null ? "page fault" : `physical ${p.last.physical}`}
          </span>
        ) : null}
      </div>
      <div>
        <p className="mb-1 text-[11px] font-bold tracking-[0.12em] text-muted-foreground uppercase">Page table (badge T = also in TLB)</p>
        <GridRenderer snapshot={p.pageCells} highlight={p.highlight} pivotId={p.pivotId} />
      </div>
      <div className="grid gap-3 sm:grid-cols-2">
        <div>
          <p className="mb-1 text-[11px] font-bold tracking-[0.12em] text-muted-foreground uppercase">Physical frames</p>
          <GridRenderer snapshot={p.frameCells} highlight={p.highlight} pivotId={p.pivotId} />
        </div>
        <div>
          <p className="mb-1 text-[11px] font-bold tracking-[0.12em] text-muted-foreground uppercase">TLB (fast cache of translations)</p>
          <GridRenderer snapshot={p.tlbCells} highlight={p.highlight} pivotId={p.pivotId} />
        </div>
      </div>
    </div>
  );
}
