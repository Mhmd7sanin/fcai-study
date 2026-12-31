"use client";

/** OS Process States visualizer page (Ch 3.1): tokens glide between the five textbook states. */
import { useMemo, useState } from "react";
import { Button } from "@/components/ui/button";
import { VizPlayerShell } from "../../../core/viz-player-shell";
import { VisualizerReportControl } from "../../../../../components/report/visualizer-report-control";
import { useVizPlayer } from "../../../core/use-viz-player";
import { FsmRenderer } from "../../../core/renderers/fsm-renderer";
import { toneFor } from "../../../core/color-roles";
import type { FsmSnapshot } from "../../../core/renderers/renderer.types";
import { processStatesMachine, EVENT_LABELS, type ProcessEventOp, type ProcessEventType, type ProcessStateName } from "./process-states-machine";

const NODES: { id: ProcessStateName; label: string; x: number; y: number }[] = [
  { id: "new", label: "New", x: 9, y: 50 },
  { id: "ready", label: "Ready", x: 33, y: 24 },
  { id: "running", label: "Running", x: 61, y: 24 },
  { id: "waiting", label: "Waiting", x: 61, y: 78 },
  { id: "terminated", label: "Terminated", x: 87, y: 50 },
];

const EDGES = [
  { id: "e-admit", from: "new", to: "ready", label: "admit", bend: 14 },
  { id: "e-dispatch", from: "ready", to: "running", label: "dispatch", bend: -8 },
  { id: "e-preempt", from: "running", to: "ready", label: "quantum expires", bend: 12 },
  { id: "e-iowait", from: "running", to: "waiting", label: "I/O request", bend: 10 },
  { id: "e-iocomplete", from: "waiting", to: "ready", label: "I/O complete", bend: 16 },
  { id: "e-exit", from: "running", to: "terminated", label: "exit", bend: -10 },
];

const EVENTS = Object.keys(EVENT_LABELS) as ProcessEventType[];

export function ProcessStatesPage() {
  const player = useVizPlayer<ReturnType<typeof processStatesMachine.initial>>();
  const [selected, setSelected] = useState("p1");
  const [endState, setEndState] = useState(() => processStatesMachine.initial());

  const state = player.current?.state ?? endState;

  const snapshot: FsmSnapshot = useMemo(() => ({
    nodes: NODES,
    edges: EDGES,
    tokens: state.processes.map((p) => ({
      id: p.id, label: p.label, nodeId: p.state, tone: toneFor(p.toneIndex),
    })),
  }), [state]);

  const fire = (event: ProcessEventType) => {
    const op: ProcessEventOp = { type: "event", processId: selected, event };
    const res = processStatesMachine.apply(endState, op);
    setEndState(res.endState);
    player.append(res.steps);
  };

  const reset = () => {
    const init = processStatesMachine.initial();
    setEndState(init);
    player.reset();
  };

  const opBar = (
    <div className="flex flex-wrap items-end gap-3 rounded-lg border border-rule bg-surface p-3 shadow-sm sm:p-4">
      <label className="text-xs font-medium text-foreground">
        Process
        <select value={selected} onChange={(e) => setSelected(e.target.value)}
          className="mt-1 block rounded-md border border-rule bg-surface px-2 py-1.5 text-sm" aria-label="Process">
          {endState.processes.map((p) => <option key={p.id} value={p.id}>{p.label} ({p.state})</option>)}
        </select>
      </label>
      <div className="flex flex-wrap gap-1.5" role="group" aria-label="Lifecycle events">
        {EVENTS.map((ev) => (
          <Button key={ev} variant="outline" size="sm" onClick={() => fire(ev)}>{EVENT_LABELS[ev].split(" (")[0]}</Button>
        ))}
      </div>
      <Button variant="ghost" size="sm" onClick={reset}>Reset all</Button>
      <p className="w-full text-xs text-muted-foreground">
        Illegal moves are refused with an explanation — try dispatching a {`waiting`} process to see why the arrow does not exist.
      </p>
    </div>
  );

  return (
    <VizPlayerShell
      player={player}
      reportSlot={
        <VisualizerReportControl subjectId="os" visualizerId="os-process-states" title="Process State Machine" chapterId="ch3"
          stepIndex={player.current ? player.index : undefined} stepCount={player.steps.length}
          stepKind={player.current?.kind} stepTitle={player.current?.narration.title}
          speed={player.speed} status={player.status} />
      }
      opBar={opBar}
      stageLabel="Process state diagram with P1, P2 and P3 tokens"
      idleHint="Pick a process, then fire a lifecycle event (Admit, Dispatch, Request I/O…). Watch its token glide along the textbook arrows — and try an illegal move to learn what the OS forbids."
    >
      <FsmRenderer snapshot={snapshot} highlight={player.current?.highlight ?? []} pivotId={player.current?.pivotId} />
    </VizPlayerShell>
  );
}
