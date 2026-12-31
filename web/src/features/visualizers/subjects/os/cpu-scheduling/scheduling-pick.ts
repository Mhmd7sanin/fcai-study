/** Next-process selection policies + their narration reasons (OS Ch 6.3). */
import type { CpuAlgorithm, SchedProc, SchedState } from "./scheduling.types";

export function pick(state: SchedState, algo: CpuAlgorithm): SchedProc {
  const ready = state.readyQueue.map((id) => state.processes.find((p) => p.id === id)!);
  switch (algo) {
    case "SJF": return ready.reduce((a, b) => (b.burst < a.burst ? b : a));
    case "SRTF": return ready.reduce((a, b) => (b.remaining < a.remaining ? b : a));
    case "PRIORITY": return ready.reduce((a, b) => (b.priority < a.priority ? b : a));
    default: return ready[0];
  }
}

/**
 * Narration reasons in Lab 4 / Ch 6 guide wording:
 * FCFS = first-come, first-served (FIFO); SJF = shortest next CPU burst;
 * SRTF = running process should have the shortest remaining time (Lab 4);
 * Priority = smallest integer is highest priority, starvation fixed by aging;
 * RR = fixed quantum, preempted process goes to the end (tail) of the queue.
 * Tie rule (guide §6.3): earlier arrival (FCFS) wins ties.
 */
export function pickWhy(algo: CpuAlgorithm, p: SchedProc, quantum: number): string {
  switch (algo) {
    case "SJF": return `${p.label} has the shortest next CPU burst (${p.burst}) among ready processes — SJF minimizes average waiting time (Lab 4).`;
    case "SRTF": return `${p.label} has the shortest remaining time (${p.remaining}); the running process should always be the one with the shortest remaining time (Lab 4).`;
    case "PRIORITY": return `${p.label} has the highest priority (priority ${p.priority}; smallest integer = highest priority, Lab 4). Starvation of low-priority processes is fixed by aging.`;
    case "RR": return `It is at the head of the ready queue; each process gets a fixed quantum (${quantum}) before preemption to the tail of the queue (Lab 4).`;
    default: return `${p.label} arrived first and has waited longest in the ready queue (FCFS, FIFO).`;
  }
}

