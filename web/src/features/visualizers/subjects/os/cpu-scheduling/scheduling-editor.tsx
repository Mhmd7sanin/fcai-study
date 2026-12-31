"use client";

/** Process-table editor + algorithm controls for the scheduling visualizer. */
import { Play, Plus, Trash2 } from "lucide-react";
import { Button } from "@/components/ui/button";
import { CPU_ALGORITHMS, MAX_PROCESSES, type CpuAlgorithm, type CpuProcessInput } from "./scheduling.types";

export interface SchedulingPreset {
  name: string;
  processes: CpuProcessInput[];
  contextSwitch?: number;
  algorithm?: CpuAlgorithm;
  quantum?: number;
}

/** Dropdown labels in the prof's full names (Lab 4 / Ch 6 slides). */
const ALGORITHM_LABELS: Record<CpuAlgorithm, string> = {
  FCFS: "FCFS — First-Come, First-Served",
  SJF: "SJF — Shortest-Job-First",
  SRTF: "SRTF — Shortest-Remaining-Time-First",
  RR: "RR — Round-Robin",
  PRIORITY: "Priority Scheduling",
};

interface SchedulingEditorProps {
  rows: CpuProcessInput[];
  onRows: (rows: CpuProcessInput[]) => void;
  algorithm: CpuAlgorithm;
  onAlgorithm: (a: CpuAlgorithm) => void;
  quantum: number;
  onQuantum: (q: number) => void;
  contextSwitch: number;
  onContextSwitch: (n: number) => void;
  presets: readonly SchedulingPreset[];
  onPreset: (preset: SchedulingPreset) => void;
  error: string | null;
  onRun: () => void;
}

const num = (v: string) => (v === "" ? 0 : Number(v));

export function SchedulingEditor({ rows, onRows, algorithm, onAlgorithm, quantum, onQuantum, contextSwitch, onContextSwitch, presets, onPreset, error, onRun }: SchedulingEditorProps) {
  const setRow = (i: number, patch: Partial<CpuProcessInput>) =>
    onRows(rows.map((r, j) => (j === i ? { ...r, ...patch } : r)));

  return (
    <div className="space-y-3 rounded-lg border border-rule bg-surface p-3 shadow-sm sm:p-4">
      <div className="flex flex-wrap items-end gap-3">
        <label className="text-xs font-medium text-foreground">
          Algorithm
          <select value={algorithm} onChange={(e) => onAlgorithm(e.target.value as CpuAlgorithm)}
            className="mt-1 block rounded-md border border-rule bg-surface px-2 py-1.5 text-sm" aria-label="Scheduling algorithm">
            {CPU_ALGORITHMS.map((a) => <option key={a} value={a}>{ALGORITHM_LABELS[a]}</option>)}
          </select>
        </label>
        {algorithm === "RR" ? (
          <label className="text-xs font-medium text-foreground">
            Quantum
            <input type="number" min={1} max={99} value={quantum} onChange={(e) => onQuantum(Math.max(1, num(e.target.value)))}
              className="mt-1 block w-20 rounded-md border border-rule bg-surface px-2 py-1.5 text-sm" aria-label="Time quantum" />
          </label>
        ) : null}
        <label className="text-xs font-medium text-foreground">
          Context-switch cost (CS)
          <input type="number" min={0} max={99} value={contextSwitch} onChange={(e) => onContextSwitch(Math.max(0, num(e.target.value)))}
            className="mt-1 block w-24 rounded-md border border-rule bg-surface px-2 py-1.5 text-sm" aria-label="Context-switch cost" />
        </label>
        <span className="w-full text-[11px] text-muted-foreground">
          CS is not an algorithm — it is the Lab 4 overhead charged on <strong>every change of job</strong> (first job: no CS).
        </span>
        <Button onClick={onRun}><Play /> Run {algorithm}</Button>
        <div className="flex flex-wrap gap-1.5">
          {presets.map((p) => (
            <Button key={p.name} variant="outline" size="sm" onClick={() => onPreset(p)}>
              {p.name}
            </Button>
          ))}
        </div>
      </div>
      <div className="overflow-x-auto">
        <table className="w-full min-w-[480px] text-sm">
          <thead>
            <tr className="text-left text-[11px] tracking-wide text-muted-foreground uppercase">
              <th className="pb-1 pr-2 font-semibold">Process</th><th className="pb-1 pr-2 font-semibold">Arrival</th>
              <th className="pb-1 pr-2 font-semibold">Burst</th><th className="pb-1 pr-2 font-semibold">Priority</th><th className="pb-1 font-semibold" />
            </tr>
          </thead>
          <tbody>
            {rows.map((r, i) => (
              <tr key={r.id ?? i} className="border-t border-rule/60">
                <td className="py-1 pr-2"><input value={r.label} onChange={(e) => setRow(i, { label: e.target.value })}
                  className="w-16 rounded border border-rule bg-surface px-1.5 py-1" aria-label={`Process ${i + 1} label`} /></td>
                <td className="py-1 pr-2"><input type="number" min={0} value={r.arrival} onChange={(e) => setRow(i, { arrival: num(e.target.value) })}
                  className="w-16 rounded border border-rule bg-surface px-1.5 py-1" aria-label={`${r.label} arrival`} /></td>
                <td className="py-1 pr-2"><input type="number" min={1} value={r.burst} onChange={(e) => setRow(i, { burst: num(e.target.value) })}
                  className="w-16 rounded border border-rule bg-surface px-1.5 py-1" aria-label={`${r.label} burst`} /></td>
                <td className="py-1 pr-2"><input type="number" min={0} value={r.priority} onChange={(e) => setRow(i, { priority: num(e.target.value) })}
                  className="w-16 rounded border border-rule bg-surface px-1.5 py-1" aria-label={`${r.label} priority`} /></td>
                <td className="py-1">
                  <Button variant="ghost" size="icon" disabled={rows.length <= 1}
                    onClick={() => onRows(rows.filter((_, j) => j !== i))} aria-label={`Remove ${r.label}`}><Trash2 /></Button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <div className="flex items-center gap-2">
        <Button variant="outline" size="sm" disabled={rows.length >= MAX_PROCESSES}
          onClick={() => onRows([...rows, { id: `p${rows.length + 1}-${rows.length}`, label: `P${rows.length + 1}`, arrival: rows.length, burst: 3, priority: 2 }])}>
          <Plus /> Add process
        </Button>
        {error ? <p role="alert" className="text-xs text-rust">{error}</p> : null}
      </div>
    </div>
  );
}
