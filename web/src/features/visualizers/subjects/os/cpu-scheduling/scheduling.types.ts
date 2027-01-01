/** Types + input validation for the CPU-scheduling machine. */

export type CpuAlgorithm = "FCFS" | "SJF" | "SRTF" | "RR" | "PRIORITY";
export const CPU_ALGORITHMS: readonly CpuAlgorithm[] = ["FCFS", "SJF", "SRTF", "RR", "PRIORITY"];

export interface CpuProcessInput { id: string; label: string; arrival: number; burst: number; priority: number }
export interface CpuRunOp {
  type: "run"; algorithm: CpuAlgorithm; quantum: number; processes: CpuProcessInput[];
  /** Context-switch overhead per job change (Lab 4: CS costs 1 unit, first job needs none). */
  contextSwitch?: number;
}

export interface SchedProc extends CpuProcessInput {
  remaining: number;
  status: "pending" | "ready" | "running" | "done";
  firstStart: number | null;
  completion: number | null;
  toneIndex: number;
}
export interface CpuSegment {
  id: string;
  processId: string | null;
  start: number;
  end: number;
  label: string;
  toneIndex: number;
  variant?: "context-switch";
}
export interface CpuMetric { id: string; label: string; waiting: number; turnaround: number; response: number }
export interface SchedState {
  algorithm: CpuAlgorithm | null;
  currentTime: number;
  processes: SchedProc[];
  readyQueue: string[];
  runningId: string | null;
  segments: CpuSegment[];
  metrics: CpuMetric[] | null;
  avgWaiting: number | null;
  avgTurnaround: number | null;
  contextSwitchCost: number;
  contextSwitchCount: number;
  cpuUtilization: number | null;
  done: boolean;
}

export const MAX_PROCESSES = 6;

export function validateProcesses(list: CpuProcessInput[]): string | null {
  if (list.length === 0) return "Add at least one process.";
  if (list.length > MAX_PROCESSES) return `At most ${MAX_PROCESSES} processes are visualized.`;
  for (const p of list) {
    if (!Number.isInteger(p.arrival) || p.arrival < 0) return `${p.label}: arrival must be a whole number ≥ 0.`;
    if (!Number.isInteger(p.burst) || p.burst < 1) return `${p.label}: burst must be a whole number ≥ 1.`;
  }
  return null;
}
