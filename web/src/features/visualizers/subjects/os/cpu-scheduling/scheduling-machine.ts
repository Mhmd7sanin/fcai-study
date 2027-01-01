/**
 * CPU-scheduling machine (OS Ch 6.3): FCFS, SJF, SRTF, RR, Priority.
 * Pure simulation -> ordered steps. See docs/visualizers/04-os-visualization-map.md.
 */
import { draft, type OpResult, type StepDraft, type VizMachine } from "../../../core/step.types";
import { arriveText, completeText, contextSwitchText, dispatchText, idleText, preemptText, summaryText } from "./scheduling-text";
import { pick, pickWhy } from "./scheduling-pick";
import type { CpuRunOp, SchedState } from "./scheduling.types";

const clone = (s: SchedState): SchedState => ({
  ...s,
  processes: s.processes.map((p) => ({ ...p })),
  readyQueue: [...s.readyQueue],
  segments: s.segments.map((x) => ({ ...x })),
  metrics: s.metrics ? s.metrics.map((m) => ({ ...m })) : null,
});
const initialState = (): SchedState => ({
  algorithm: null, currentTime: 0, processes: [], readyQueue: [], runningId: null,
  segments: [], metrics: null, avgWaiting: null, avgTurnaround: null,
  contextSwitchCost: 0, contextSwitchCount: 0, cpuUtilization: null, done: false,
});
export const schedulingMachine: VizMachine<SchedState, CpuRunOp> = {
  initial: initialState,
  apply(_from, op) {
    const steps: StepDraft<SchedState>[] = [];
    const state = initialState();
    state.algorithm = op.algorithm;
    state.contextSwitchCost = Math.max(0, Math.floor(op.contextSwitch ?? 0) || 0);
    state.processes = op.processes.map((p, i) => ({
      ...p, remaining: p.burst, status: "pending", firstStart: null, completion: null, toneIndex: i,
    }));
    const pending = [...state.processes].sort((a, b) => a.arrival - b.arrival);
    const quantum = Math.max(1, Math.floor(op.quantum) || 1);
    const emit = (kind: string, narration: ReturnType<typeof arriveText>, weight: number, highlight: string[] = []) =>
      steps.push(draft({ kind, state: clone(state), narration, highlight, weight }));

    emit("sched.start", {
      title: `Run ${op.algorithm}`,
      body: `${op.processes.length} processes enter the system. ${op.algorithm === "RR"
        ? `Round-robin grants each process at most ${quantum} time unit(s) per turn, then preempts it to the tail of the ready queue.`
        : op.algorithm === "PRIORITY"
          ? "Priority scheduling here is nonpreemptive (the guide's worked variant): a higher-priority arrival waits until the CPU is free. Ties break by FCFS (earlier arrival first)."
          : op.algorithm === "SJF"
            ? "SJF here is nonpreemptive and uses the next CPU burst; ties break by FCFS. SRTF is its preemptive variant."
            : "Watch the ready queue and the Gantt chart as each decision is made."}`,
    }, 0.8);

    if (op.processes.length === 0) {
      emit("sched.empty", {
        title: "No processes to schedule",
        body: "Add at least one process with a burst time, then press Run again.",
      }, 1);
      return { steps, endState: state } satisfies OpResult<SchedState>;
    }

    const addArrivals = () => {
      while (pending.length > 0 && pending[0].arrival <= state.currentTime) {
        const p = pending.shift()!;
        p.status = "ready";
        state.readyQueue.push(p.id);
        emit("sched.arrive", arriveText(p.label, p.arrival), 0.7, [`proc-${p.id}`]);
      }
    };

    let segSeq = 0;
    let lastRunnerId: string | null = null;
    const csCost = state.contextSwitchCost;
    while (state.processes.some((p) => p.status !== "done")) {
      addArrivals();
      if (state.readyQueue.length === 0) {
        const nextAt = pending[0].arrival;
        state.segments.push({ id: `seg-${segSeq++}`, processId: null, start: state.currentTime, end: nextAt, label: "idle", toneIndex: -1 });
        emit("sched.idle", idleText(state.currentTime, nextAt), 1, []);
        state.currentTime = nextAt;
        lastRunnerId = null; // after idle the next dispatch needs no switch (Lab 4 first-job rule)
        continue;
      }
      const proc = pick(state, op.algorithm);
      state.readyQueue = state.readyQueue.filter((id) => id !== proc.id);
      // Lab 4 CS rule: paid on every move to a DIFFERENT job; first job needs none.
      if (csCost > 0 && lastRunnerId !== null && lastRunnerId !== proc.id) {
        const prev = state.processes.find((p) => p.id === lastRunnerId)!;
        const csId = `seg-${segSeq++}`;
        const csStart = state.currentTime;
        state.segments.push({
          id: csId, processId: null, start: csStart, end: csStart + csCost,
          label: "CS", toneIndex: -1, variant: "context-switch",
        });
        state.currentTime = csStart + csCost;
        state.contextSwitchCount += 1;
        emit("sched.context-switch", contextSwitchText(prev.label, proc.label, csStart, state.currentTime, csCost), 1.2, [csId]);
        addArrivals(); // jobs arriving during the switch join the queue (Lab 4 RR trace)
      }
      lastRunnerId = proc.id;
      proc.status = "running";
      state.runningId = proc.id;
      proc.firstStart ??= state.currentTime;

      let sliceEnd = state.currentTime + proc.remaining;
      let preemptBy: { label: string; burst: number } | null = null;
      if (op.algorithm === "RR") sliceEnd = Math.min(sliceEnd, state.currentTime + quantum);
      if (op.algorithm === "SRTF") {
        for (const q of pending) {
          if (q.arrival <= state.currentTime) continue;
          const remainingAt = proc.remaining - (q.arrival - state.currentTime);
          if (q.arrival < sliceEnd && q.burst < remainingAt) {
            sliceEnd = q.arrival;
            preemptBy = { label: q.label, burst: q.burst };
            break;
          }
        }
      }
      const slice = sliceEnd - state.currentTime;
      proc.remaining -= slice;
      const segId = `seg-${segSeq++}`;
      state.segments.push({ id: segId, processId: proc.id, start: state.currentTime, end: sliceEnd, label: proc.label, toneIndex: proc.toneIndex });
      emit("sched.dispatch", dispatchText(proc.label, state.currentTime, sliceEnd, pickWhy(op.algorithm, proc, quantum), proc.remaining), 1.4, [segId]);

      state.currentTime = sliceEnd;
      state.runningId = null;
      if (proc.remaining === 0) {
        proc.status = "done";
        proc.completion = sliceEnd;
        const turnaround = sliceEnd - proc.arrival;
        emit("sched.complete", completeText(proc.label, sliceEnd, turnaround - proc.burst, turnaround), 1.5, [segId]);
      } else {
        // Lab 4 RR rule: jobs arriving by the expiry instant join the queue
        // BEFORE the preempted job rejoins the back of it.
        state.currentTime = sliceEnd;
        addArrivals();
        proc.status = "ready";
        state.readyQueue.push(proc.id);
        const reason = preemptBy
          ? `${preemptBy.label} arrives with burst ${preemptBy.burst}, shorter than ${proc.label}'s remaining ${proc.remaining}.`
          : `Its quantum of ${quantum} expires; other ready processes go first.`;
        emit("sched.preempt", preemptText(proc.label, sliceEnd, reason), 1.4, [segId]);
      }
    }

    state.metrics = state.processes.map((p) => ({
      id: p.id, label: p.label,
      waiting: (p.completion ?? 0) - p.arrival - p.burst,
      turnaround: (p.completion ?? 0) - p.arrival,
      response: (p.firstStart ?? 0) - p.arrival,
    }));
    state.avgWaiting = state.metrics.reduce((a, m) => a + m.waiting, 0) / state.metrics.length;
    state.avgTurnaround = state.metrics.reduce((a, m) => a + m.turnaround, 0) / state.metrics.length;
    const totalBurst = state.processes.reduce((a, p) => a + p.burst, 0);
    state.cpuUtilization = state.currentTime > 0 ? totalBurst / state.currentTime : 0;
    state.done = true;
    const csNote = state.contextSwitchCost > 0
      ? ` ${state.contextSwitchCount} context switches cost ${state.contextSwitchCount * state.contextSwitchCost} time units — CPU utilization ${Math.round(state.cpuUtilization * 1000) / 10}%.`
      : "";
    emit("sched.summary", summaryText(state.avgWaiting, state.avgTurnaround, state.currentTime, csNote), 1.6, []);
    const result: OpResult<SchedState> = { steps, endState: state };
    return result;
  },
};
