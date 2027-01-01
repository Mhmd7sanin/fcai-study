"use client";

/** OS CPU Scheduling visualizer page (Ch 6.3): scheduling machine + Gantt timeline + ready queue. */
import { useMemo, useState } from "react";
import { VizPlayerShell } from "../../../core/viz-player-shell";
import { VisualizerReportControl } from "../../../../../components/report/visualizer-report-control";
import { useVizPlayer } from "../../../core/use-viz-player";
import { TimelineRenderer } from "../../../core/renderers/timeline-renderer";
import { ArrayRenderer } from "../../../core/renderers/array-renderer";
import { toneClasses, toneFor } from "../../../core/color-roles";
import type { TimelineSnapshot } from "../../../core/renderers/renderer.types";
import type { PseudocodeListing } from "../../../core/pseudocode-pane";
import { schedulingMachine } from "./scheduling-machine";
import { SchedulingEditor } from "./scheduling-editor";
import { SCHEDULING_PRESETS } from "./scheduling-presets";
import { validateProcesses, type CpuAlgorithm, type CpuProcessInput, type CpuRunOp } from "./scheduling.types";


const PSEUDOCODE: PseudocodeListing = {
  title: "Dispatcher loop",
  lines: [
    "while not all processes done:",
    "  move new arrivals into the ready queue",
    "  if ready queue empty: idle until next arrival",
    "  pick the next process (per algorithm)",
    "  run it (quantum / preemption rules apply)",
    "  on completion: record waiting & turnaround",
    "record averages",
  ],
};

export function SchedulingPage() {
  const player = useVizPlayer<ReturnType<typeof schedulingMachine.initial>>();
  const [algorithm, setAlgorithm] = useState<CpuAlgorithm>("FCFS");
  const [quantum, setQuantum] = useState(2);
  const [contextSwitch, setContextSwitch] = useState(0);
  const textbook = SCHEDULING_PRESETS.find((p) => p.name === "Textbook mix") ?? SCHEDULING_PRESETS[0];
  const [rows, setRows] = useState<CpuProcessInput[]>(textbook.processes.map((p) => ({ ...p })));
  const [error, setError] = useState<string | null>(null);

  const initial = useMemo(() => schedulingMachine.initial(), []);
  const state = player.current?.state ?? initial;
  const finalState = player.steps[player.steps.length - 1]?.state;
  const axisMax = Math.max(10, finalState?.currentTime ?? 0, ...state.segments.map((s) => s.end));

  const snapshot: TimelineSnapshot = useMemo(() => ({
    axisMax,
    cursor: state.currentTime,
    lanes: [{
        id: "cpu", label: "CPU",
        segments: state.segments.map((s) => ({
          id: s.id, start: s.start, end: s.end, label: s.label,
          tone: s.processId === null ? "plain" : toneFor(s.toneIndex),
          variant: s.variant,
        })),
      }],
  }), [axisMax, state]);

  const run = () => {
    const normalized = rows.map((r, i) => ({ ...r, id: `p${i + 1}` }));
    const err = validateProcesses(normalized);
    if (err) { setError(err); return; }
    setError(null);
    const op: CpuRunOp = { type: "run", algorithm, quantum, processes: normalized, contextSwitch };
    player.load(schedulingMachine.apply(schedulingMachine.initial(), op).steps);
  };

  const lookup = (id: string) => state.processes.find((p) => p.id === id);
  const queueCells = state.readyQueue.map((id) => ({
    id: `proc-${id}`, label: lookup(id)?.label ?? id,
    sublabel: lookup(id) ? `rem ${lookup(id)!.remaining}` : undefined, tone: toneFor(lookup(id)?.toneIndex ?? 0),
  }));

  const sidePanel = state.metrics ? (
    <div className="rounded-lg border border-rule bg-surface p-3 shadow-sm" data-testid="sched-metrics">
      <p className="mb-2 text-[11px] font-bold tracking-[0.12em] text-muted-foreground uppercase">Metrics — {state.algorithm}</p>
      <table className="w-full text-[13px]">
        <thead><tr className="text-left text-muted-foreground"><th className="pb-1 font-medium">Proc</th><th className="pb-1 font-medium">Wait</th><th className="pb-1 font-medium">Turnaround</th><th className="pb-1 font-medium">Response</th></tr></thead>
        <tbody>
          {state.metrics.map((m) => (
            <tr key={m.id} className="border-t border-rule/60 tabular-nums">
              <td className="py-1 font-semibold">{m.label}</td><td className="py-1">{m.waiting}</td><td className="py-1">{m.turnaround}</td><td className="py-1">{m.response}</td>
            </tr>
          ))}
        </tbody>
      </table>
      <p className="mt-2 text-[13px] tabular-nums">
        Avg waiting <strong>{state.avgWaiting?.toFixed(2)}</strong> · Avg turnaround <strong>{state.avgTurnaround?.toFixed(2)}</strong>
      </p>
      {state.contextSwitchCost > 0 ? (
        <p className="mt-1 text-[13px] tabular-nums" data-testid="sched-cs">
          Context switches <strong>{state.contextSwitchCount}</strong> · CPU utilization{" "}
          <strong>{state.cpuUtilization !== null ? `${Math.round(state.cpuUtilization * 1000) / 10}%` : "—"}</strong>{" "}
          <span className="text-muted-foreground">(Lab 4 comparison metrics)</span>
        </p>
      ) : null}
    </div>
  ) : null;

  return (
    <VizPlayerShell
      player={player}
      reportSlot={
        <VisualizerReportControl subjectId="os" visualizerId="os-cpu-scheduling" title="CPU Scheduling Player" chapterId="ch6"
          stepIndex={player.current ? player.index : undefined} stepCount={player.steps.length}
          stepKind={player.current?.kind} stepTitle={player.current?.narration.title}
          speed={player.speed} status={player.status} />
      }
      opBar={
        <SchedulingEditor rows={rows} onRows={(r) => { setRows(r); setError(null); }}
          algorithm={algorithm} onAlgorithm={setAlgorithm} quantum={quantum} onQuantum={setQuantum}
          contextSwitch={contextSwitch} onContextSwitch={setContextSwitch}
          presets={SCHEDULING_PRESETS}
          onPreset={(p) => {
            setRows(p.processes.map((x) => ({ ...x })));
            setError(null);
            if (p.contextSwitch !== undefined) setContextSwitch(p.contextSwitch);
            if (p.algorithm) setAlgorithm(p.algorithm);
            if (p.quantum !== undefined) setQuantum(p.quantum);
          }}
          error={error} onRun={run} />
      }
      stageLabel={`CPU scheduling Gantt chart at t=${state.currentTime}`}
      idleHint="Set arrival and burst times, pick an algorithm, then press Run. The player will dispatch processes one decision at a time — watch the ready queue to see why each choice is made."
      pseudocode={PSEUDOCODE}
      sidePanel={sidePanel}
    >
      <TimelineRenderer snapshot={snapshot} highlight={player.current?.highlight ?? []} pivotId={player.current?.pivotId} />
      {state.processes.length > 0 ? (
        <div aria-label="Gantt chart legend" role="list" className="mt-2 flex flex-wrap items-center gap-x-3 gap-y-1.5 text-[11px] text-muted-foreground">
          {state.processes.map((process) => (
            <span key={process.id} role="listitem" className="inline-flex items-center gap-1.5">
              <span aria-hidden="true" className={`size-3 shrink-0 rounded-sm ${toneClasses(toneFor(process.toneIndex))}`} />
              {process.label}
            </span>
          ))}
          {state.contextSwitchCost > 0 ? (
            <span role="listitem" className="inline-flex items-center gap-1.5">
              <span
                aria-hidden="true"
                className="size-3 shrink-0 rounded-sm border border-zinc-700 bg-zinc-900"
                style={{ backgroundImage: "repeating-linear-gradient(135deg, rgba(255,255,255,.26) 0 2px, transparent 2px 8px)" }}
              />
              CS · context-switch overhead
            </span>
          ) : null}
        </div>
      ) : null}
      <div className="mt-3">
        <p className="mb-1 text-[11px] font-bold tracking-[0.12em] text-muted-foreground uppercase">
          Ready queue{state.runningId ? ` · running: ${lookup(state.runningId)?.label ?? ""}` : ""}
        </p>
        <ArrayRenderer cells={queueCells} highlight={[]} headId={queueCells[0]?.id} />
      </div>
      <p className="mt-2 text-xs text-muted-foreground tabular-nums">current time t={state.currentTime}</p>
    </VizPlayerShell>
  );
}
