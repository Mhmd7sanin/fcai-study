"use client";

/**
 * Effective-access-time panel (OS Ch 8, Silberschatz 9th ed. §8.5).
 * Book timing parameters: t_mem = 100 ns, t_TLB = 20 ns;
 * EAT = α·(t_TLB + t_mem) + (1−α)·(t_TLB + 2·t_mem), α = observed TLB hit ratio.
 */
interface PagingEatPanelProps {
  tMem: number;
  onTMem: (n: number) => void;
  tTlb: number;
  onTTlb: (n: number) => void;
  translations: number;
  tlbHits: number;
}

export function pagingEat(alpha: number, tTlb: number, tMem: number): number {
  return alpha * (tTlb + tMem) + (1 - alpha) * (tTlb + 2 * tMem);
}

export function PagingEatPanel({ tMem, onTMem, tTlb, onTTlb, translations, tlbHits }: PagingEatPanelProps) {
  const alpha = translations > 0 ? tlbHits / translations : null;
  const eat = alpha === null ? null : pagingEat(alpha, tTlb, tMem);
  return (
    <div className="rounded-lg border border-rule bg-surface p-3 shadow-sm" data-testid="paging-eat">
      <p className="mb-2 text-[11px] font-bold tracking-[0.12em] text-muted-foreground uppercase">Effective access time (Ch 8)</p>
      <div className="flex flex-wrap gap-3">
        <label className="text-xs font-medium text-foreground">
          Memory access t_mem (ns)
          <input type="number" min={1} value={tMem} onChange={(e) => onTMem(Math.max(1, Number(e.target.value) || 1))}
            className="mt-1 block w-24 rounded-md border border-rule bg-surface px-2 py-1.5 text-sm tabular-nums" aria-label="Memory access time ns" />
        </label>
        <label className="text-xs font-medium text-foreground">
          TLB lookup t_TLB (ns)
          <input type="number" min={0} value={tTlb} onChange={(e) => onTTlb(Math.max(0, Number(e.target.value) || 0))}
            className="mt-1 block w-24 rounded-md border border-rule bg-surface px-2 py-1.5 text-sm tabular-nums" aria-label="TLB lookup time ns" />
        </label>
      </div>
      <p className="mt-2 font-mono text-[12px] leading-relaxed text-ink-soft">
        EAT = α·(t_TLB + t_mem) + (1−α)·(t_TLB + 2·t_mem)
      </p>
      {alpha !== null && eat !== null ? (
        <p className="mt-1 text-[13px] tabular-nums" data-testid="paging-eat-value">
          α = {tlbHits}/{translations} = {alpha.toFixed(2)} → EAT <strong>{eat.toFixed(1)} ns</strong>
          {tMem > 0 ? ` (${Math.round((eat / tMem) * 100 - 100)}% over the ${tMem} ns ideal)` : ""}
        </p>
      ) : (
        <p className="mt-1 text-[13px] text-muted-foreground">
          Translate a few addresses twice — α is your observed TLB hit ratio. (Book example: α=0.80 → 140 ns.)
        </p>
      )}
    </div>
  );
}
