"use client";

/** Address/config controls for the paging visualizer. */
import { Button } from "@/components/ui/button";

const PAGE_SIZES = [16, 32, 64] as const;

interface PagingControlsProps {
  pageSize: number;
  onConfigure: (size: number) => void;
  address: number;
  maxAddress: number;
  onAddress: (a: number) => void;
  onTranslate: () => void;
  onReset: () => void;
  error: string | null;
  statsLine: string;
}

export function PagingControls(p: PagingControlsProps) {
  return (
    <div className="flex flex-wrap items-end gap-3 rounded-lg border border-rule bg-surface p-3 shadow-sm sm:p-4">
      <label className="text-xs font-medium text-foreground">
        Page size (bytes)
        <select value={p.pageSize} onChange={(e) => p.onConfigure(Number(e.target.value))}
          className="mt-1 block rounded-md border border-rule bg-surface px-2 py-1.5 text-sm" aria-label="Page size">
          {PAGE_SIZES.map((s) => <option key={s} value={s}>{s} B</option>)}
        </select>
      </label>
      <label className="text-xs font-medium text-foreground">
        Logical address (0–{p.maxAddress})
        <input type="number" min={0} max={p.maxAddress} value={p.address}
          onChange={(e) => p.onAddress(Number(e.target.value))}
          className="mt-1 block w-32 rounded-md border border-rule bg-surface px-2 py-1.5 text-sm" aria-label="Logical address" />
      </label>
      <Button onClick={p.onTranslate}>Translate</Button>
      <Button variant="outline" onClick={p.onReset}>Reset table &amp; TLB</Button>
      {p.error ? <p role="alert" className="text-xs text-rust">{p.error}</p> : null}
      <p className="w-full text-xs text-muted-foreground tabular-nums">{p.statsLine}</p>
    </div>
  );
}
