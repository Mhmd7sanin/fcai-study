"use client";

import { cn } from "@/lib/utils";

export interface PseudocodeListing {
  title: string;
  lines: readonly string[];
}

interface PseudocodePaneProps {
  listing: PseudocodeListing | null;
  activeLines: readonly number[];
}

/** Textbook pseudocode with the current step's lines lit (docs/visualizers/01 §4.3). */
export function PseudocodePane({ listing, activeLines }: PseudocodePaneProps) {
  if (!listing) return null;
  const active = new Set(activeLines);
  return (
    <div className="rounded-lg border border-rule bg-surface p-3 shadow-sm">
      <p className="mb-2 text-[11px] font-bold tracking-[0.12em] text-muted-foreground uppercase">
        {listing.title}
      </p>
      <ol className="font-mono text-xs leading-relaxed">
        {listing.lines.map((line, i) => (
          <li
            key={i}
            aria-current={active.has(i) ? "true" : undefined}
            className={cn(
              "rounded px-1.5 py-0.5 whitespace-pre-wrap",
              active.has(i) ? "bg-gold-wash font-semibold text-foreground" : "text-ink-soft",
            )}
          >
            {line}
          </li>
        ))}
      </ol>
    </div>
  );
}
