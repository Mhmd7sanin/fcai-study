"use client";

/** CAO Pipeline visualizer page (Ch 4.5–4.7): instruction wave with forwarding + load-use bubbles. */
import { useMemo, useState } from "react";
import { Play, Plus, Trash2 } from "lucide-react";
import { Button } from "@/components/ui/button";
import { VizPlayerShell } from "../../../core/viz-player-shell";
import { VisualizerReportControl } from "../../../../../components/report/visualizer-report-control";
import { useVizPlayer } from "../../../core/use-viz-player";
import { TimelineRenderer } from "../../../core/renderers/timeline-renderer";
import type { TimelineSnapshot } from "../../../core/renderers/renderer.types";
import { pipelineMachine, type InstrType, type PipelineInstr } from "./pipeline-machine";
import { PIPELINE_PRESETS } from "./pipeline-presets";

const REGS = ["—", "$t0", "$t1", "$t2", "$t3", "$t4", "$t5", "$s0", "$s1", "$s2"] as const;
const TYPES: InstrType[] = ["ALU", "LOAD", "STORE", "BRANCH"];
const MAX_INSTR = 8;

const PSEUDOCODE = {
  title: "5-stage pipeline (per cycle)",
  lines: [
    "IF: fetch instruction, PC += 4",
    "ID: decode, read registers",
    "EX: ALU operation (forwarding muxes here)",
    "MEM: load/store data memory",
    "WB: write result back to registers",
    "load-use: stall in ID, insert a bubble",
  ],
};

const freshDraft = (n: number): PipelineInstr & { src1: string; src2: string; dest: string } => ({
  id: `i${n}`, label: "", type: "ALU", reads: [], writes: [], src1: "$t1", src2: "$t2", dest: "$t0",
});

export function PipelinePage() {
  const player = useVizPlayer<ReturnType<typeof pipelineMachine.initial>>();
  const [rows, setRows] = useState<(PipelineInstr & { src1: string; src2: string; dest: string })[]>(
    PIPELINE_PRESETS[2].instructions.map((p) => ({ ...p, src1: p.reads[0] ?? "—", src2: p.reads[1] ?? "—", dest: p.writes[0] ?? "—" })),
  );
  const [error, setError] = useState<string | null>(null);

  const initial = useMemo(() => pipelineMachine.initial(), []);
  const state = player.current?.state ?? initial;
  const snapshot: TimelineSnapshot = {
    lanes: state.lanes,
    axisMax: Math.max(state.totalCycles + 1, 6),
    cursor: state.currentCycle,
  };

  const run = () => {
    const instructions: PipelineInstr[] = [];
    for (const [i, r] of rows.entries()) {
      if (!r.label.trim()) { setError(`Instruction ${i + 1}: give it a label like “add $t0,$t1,$t2”.`); return; }
      instructions.push({
        id: `i${i + 1}`, label: r.label.trim(), type: r.type,
        reads: [r.src1, r.src2].filter((x) => x !== "—"),
        writes: r.dest === "—" ? [] : [r.dest],
      });
    }
    if (instructions.length === 0) { setError("Add at least one instruction."); return; }
    setError(null);
    player.load(pipelineMachine.apply(pipelineMachine.initial(), { type: "run", instructions }).steps);
  };

  const setRow = (i: number, patch: Partial<(typeof rows)[number]>) =>
    setRows((rs) => rs.map((r, j) => (j === i ? { ...r, ...patch } : r)));

  const opBar = (
    <div className="space-y-3 rounded-lg border border-rule bg-surface p-3 shadow-sm sm:p-4">
      <div className="flex flex-wrap items-center gap-2">
        <Button onClick={run}><Play /> Run pipeline</Button>
        {PIPELINE_PRESETS.map((p) => (
          <Button key={p.name} variant="outline" size="sm" title={p.blurb}
            onClick={() => { setRows(p.instructions.map((x) => ({ ...x, src1: x.reads[0] ?? "—", src2: x.reads[1] ?? "—", dest: x.writes[0] ?? "—" }))); setError(null); }}>
            {p.name}
          </Button>
        ))}
      </div>
      <div className="space-y-1.5">
        {rows.map((r, i) => (
          <div key={i} className="flex flex-wrap items-center gap-1.5">
            <input value={r.label} onChange={(e) => setRow(i, { label: e.target.value })} placeholder={`add $t0,$t1,$t2`}
              className="w-44 rounded border border-rule bg-surface px-1.5 py-1 font-mono text-[13px]" aria-label={`Instruction ${i + 1} label`} />
            <select value={r.type} onChange={(e) => setRow(i, { type: e.target.value as InstrType })}
              className="rounded border border-rule bg-surface px-1.5 py-1 text-[13px]" aria-label={`Instruction ${i + 1} type`}>
              {TYPES.map((t) => <option key={t}>{t}</option>)}
            </select>
            <span className="text-[11px] text-muted-foreground">reads</span>
            {[r.src1, r.src2].map((v, k) => (
              <select key={k} value={v} onChange={(e) => setRow(i, k === 0 ? { src1: e.target.value } : { src2: e.target.value })}
                className="rounded border border-rule bg-surface px-1 py-1 font-mono text-[12px]" aria-label={`Instruction ${i + 1} operand ${k + 1}`}>
                {REGS.map((x) => <option key={x}>{x}</option>)}
              </select>
            ))}
            <span className="text-[11px] text-muted-foreground">writes</span>
            <select value={r.dest} onChange={(e) => setRow(i, { dest: e.target.value })}
              className="rounded border border-rule bg-surface px-1 py-1 font-mono text-[12px]" aria-label={`Instruction ${i + 1} destination`}>
              {REGS.map((x) => <option key={x}>{x}</option>)}
            </select>
            <Button variant="ghost" size="icon" disabled={rows.length <= 1}
              onClick={() => setRows((rs) => rs.filter((_, j) => j !== i))} aria-label={`Remove instruction ${i + 1}`}><Trash2 /></Button>
          </div>
        ))}
      </div>
      <div className="flex items-center gap-2">
        <Button variant="outline" size="sm" disabled={rows.length >= MAX_INSTR}
          onClick={() => setRows((rs) => [...rs, freshDraft(rs.length + 1)])}><Plus /> Add instruction</Button>
        {error ? <p role="alert" className="text-xs text-rust">{error}</p> : null}
      </div>
      <p className="text-xs text-muted-foreground">
        Forwarding covers ALU→EX dependencies. A load feeding the very next instruction costs exactly one bubble — try the load-use preset, then delete the lw and watch it vanish.
      </p>
    </div>
  );

  return (
    <VizPlayerShell
      player={player}
      reportSlot={
        <VisualizerReportControl subjectId="coa" visualizerId="coa-pipeline" title="Pipeline & Hazards Wave" chapterId="ch4"
          stepIndex={player.current ? player.index : undefined} stepCount={player.steps.length}
          stepKind={player.current?.kind} stepTitle={player.current?.narration.title}
          speed={player.speed} status={player.status} />
      }
      opBar={opBar}
      stageLabel="Pipeline stage occupancy by cycle"
      idleHint="Pick a preset or write instructions with their register reads/writes, then press Run pipeline. Each cycle fills one more diagonal of the wave — bubbles (rust) mark load-use stalls."
      pseudocode={PSEUDOCODE}
      sidePanel={
        <div className="rounded-lg border border-rule bg-surface p-3 shadow-sm" data-testid="pipe-stats">
          <p className="mb-1 text-[11px] font-bold tracking-[0.12em] text-muted-foreground uppercase">Pipeline totals</p>
          <p className="text-[13px] tabular-nums">
            cycles <strong>{state.totalCycles || "—"}</strong> · bubbles <strong>{state.bubbles}</strong> · forwarded operands <strong>{state.forwards}</strong>
            {state.scheduled.length > 0 && state.done ? (
              <> · CPI <strong>{(state.totalCycles / state.scheduled.length).toFixed(2)}</strong></>
            ) : null}
          </p>
        </div>
      }
    >
      <TimelineRenderer snapshot={snapshot} highlight={player.current?.highlight ?? []} pivotId={player.current?.pivotId} />
      <p className="mt-2 text-xs text-muted-foreground tabular-nums">
        cycle {state.currentCycle || "—"} of {state.totalCycles || "—"} · IF → ID → EX → MEM → WB
      </p>
    </VizPlayerShell>
  );
}
