import { describe, expect, it } from "vitest";
import { schedulingMachine } from "../scheduling-machine";
import type { CpuAlgorithm, CpuProcessInput } from "../scheduling.types";

/** The prof's own worked sets, verbatim (guide §6.3 + Lab 4 q=10 example). */
const GUIDE_SET: CpuProcessInput[] = [
  { id: "p1", label: "P1", arrival: 0, burst: 7, priority: 3 },
  { id: "p2", label: "P2", arrival: 1, burst: 4, priority: 1 },
  { id: "p3", label: "P3", arrival: 2, burst: 1, priority: 4 },
  { id: "p4", label: "P4", arrival: 3, burst: 4, priority: 2 },
  { id: "p5", label: "P5", arrival: 4, burst: 3, priority: 5 },
];

const LAB_Q10: CpuProcessInput[] = [
  { id: "p1", label: "P1", arrival: 0, burst: 10, priority: 2 },
  { id: "p2", label: "P2", arrival: 0, burst: 29, priority: 2 },
  { id: "p3", label: "P3", arrival: 0, burst: 3, priority: 2 },
  { id: "p4", label: "P4", arrival: 0, burst: 7, priority: 2 },
  { id: "p5", label: "P5", arrival: 0, burst: 12, priority: 2 },
];

const run = (algorithm: CpuAlgorithm, processes: CpuProcessInput[], quantum = 2) =>
  schedulingMachine.apply(schedulingMachine.initial(), { type: "run", algorithm, quantum, processes, contextSwitch: 0 });

describe("prof guide §6.3 five-process set (P1 0/7/3, P2 1/4/1, P3 2/1/4, P4 3/4/2, P5 4/3/5)", () => {
  it("FCFS: avg waiting 7.20, avg turnaround 11.00 (guide §6.3.1)", () => {
    const { endState } = run("FCFS", GUIDE_SET);
    expect(endState.segments.map((s) => s.label)).toEqual(["P1", "P2", "P3", "P4", "P5"]);
    expect(endState.avgWaiting).toBeCloseTo(7.2);
    expect(endState.avgTurnaround).toBeCloseTo(11.0);
  });

  it("SJF nonpreemptive: P3,P5 jump ahead; ties by FCFS (guide §6.3.2: 6.20 / 10.00)", () => {
    const { endState } = run("SJF", GUIDE_SET);
    expect(endState.segments.map((s) => s.label)).toEqual(["P1", "P3", "P5", "P2", "P4"]);
    expect(endState.avgWaiting).toBeCloseTo(6.2);
    expect(endState.avgTurnaround).toBeCloseTo(10.0);
  });

  it("Priority nonpreemptive: smallest integer first, ties FCFS (guide §6.3.3: 7.80 / 11.60)", () => {
    const { endState } = run("PRIORITY", GUIDE_SET);
    expect(endState.segments.map((s) => s.label)).toEqual(["P1", "P2", "P4", "P3", "P5"]);
    expect(endState.avgWaiting).toBeCloseTo(7.8);
    expect(endState.avgTurnaround).toBeCloseTo(11.6);
  });

  it("RR q=2 slice order matches the guide Gantt sequence", () => {
    const { endState } = run("RR", GUIDE_SET, 2);
    expect(endState.segments.map((s) => s.label)).toEqual([
      "P1", "P2", "P3", "P1", "P4", "P5", "P2", "P1", "P4", "P5", "P1",
    ]);
    // P3 arrives at t=2 exactly as P1's quantum ends -> queued before P1 (Lab 4 rule).
    expect(endState.segments[2].label).toBe("P3");
  });
});

describe("Lab 4 q=10 example (all arrive 0; bursts 10, 29, 3, 7, 12)", () => {
  it("FCFS avg waiting 28ms, SJF 13ms, RR 23ms (Lab 4 worked numbers)", () => {
    expect(run("FCFS", LAB_Q10).endState.avgWaiting).toBeCloseTo(28);
    expect(run("SJF", LAB_Q10).endState.avgWaiting).toBeCloseTo(13);
    expect(run("RR", LAB_Q10, 10).endState.avgWaiting).toBeCloseTo(23);
  });

  it("SJF order is P3, P4, P1, P5, P2 (Lab 4 chart)", () => {
    const { endState } = run("SJF", LAB_Q10);
    expect(endState.segments.map((s) => s.label)).toEqual(["P3", "P4", "P1", "P5", "P2"]);
  });
});
