"use client";

/** Configuration + address controls for the cache visualizer. */
import { Button } from "@/components/ui/button";
import { MEMORY_BYTES, type CacheConfig } from "./cache-machine";

export interface CachePreset { name: string; label: string; addresses: number[]; config?: CacheConfig }

interface CacheControlsProps {
  sizeBytes: number;
  onSize: (n: number) => void;
  blockSize: number;
  onBlock: (n: number) => void;
  waysLabel: string;
  onWays: (w: string) => void;
  onConfigure: () => void;
  address: number;
  onAddress: (a: number) => void;
  onAccess: () => void;
  presets: readonly CachePreset[];
  onPreset: (preset: CachePreset) => void;
  error: string | null;
  statsLine: string;
}

export function CacheControls(p: CacheControlsProps) {
  return (
    <div className="space-y-3 rounded-lg border border-rule bg-surface p-3 shadow-sm sm:p-4">
      <div className="flex flex-wrap items-end gap-3">
        <label className="text-xs font-medium text-foreground">
          Cache size
          <select value={p.sizeBytes} onChange={(e) => p.onSize(Number(e.target.value))}
            className="mt-1 block rounded-md border border-rule bg-surface px-2 py-1.5 text-sm" aria-label="Cache size">
            {[32, 128, 256, 512].map((s) => <option key={s} value={s}>{s} B</option>)}
          </select>
        </label>
        <label className="text-xs font-medium text-foreground">
          Block size
          <select value={p.blockSize} onChange={(e) => p.onBlock(Number(e.target.value))}
            className="mt-1 block rounded-md border border-rule bg-surface px-2 py-1.5 text-sm" aria-label="Block size">
            {[4, 16, 32, 64].map((s) => <option key={s} value={s}>{s === 4 ? "4 B (1 word)" : `${s} B`}</option>)}
          </select>
        </label>
        <label className="text-xs font-medium text-foreground">
          Associativity
          <select value={p.waysLabel} onChange={(e) => p.onWays(e.target.value)}
            className="mt-1 block rounded-md border border-rule bg-surface px-2 py-1.5 text-sm" aria-label="Associativity">
            <option value="1">Direct (1-way)</option>
            <option value="2">2-way set-assoc</option>
            <option value="4">4-way set-assoc</option>
            <option value="full">Fully associative</option>
          </select>
        </label>
        <Button variant="outline" onClick={p.onConfigure}>Apply &amp; clear cache</Button>
      </div>
      <div className="flex flex-wrap items-end gap-3">
        <label className="text-xs font-medium text-foreground">
          Byte address (0–{MEMORY_BYTES - 1})
          <input type="number" min={0} max={MEMORY_BYTES - 1} value={p.address}
            onChange={(e) => p.onAddress(Number(e.target.value))}
            className="mt-1 block w-32 rounded-md border border-rule bg-surface px-2 py-1.5 text-sm" aria-label="Byte address" />
        </label>
        <Button onClick={p.onAccess}>Access</Button>
        <div className="flex flex-wrap gap-1.5">
          {p.presets.map((t) => (
            <Button key={t.name} variant="outline" size="sm" title={t.label} onClick={() => p.onPreset(t)}>
              ▶ {t.name}
            </Button>
          ))}
        </div>
      </div>
      {p.error ? <p role="alert" className="text-xs text-rust">{p.error}</p> : null}
      <p className="text-xs text-muted-foreground tabular-nums">{p.statsLine}</p>
    </div>
  );
}
