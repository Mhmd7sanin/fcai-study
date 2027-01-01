import { describe, expect, it } from "vitest";
import { schedulingMachine } from "../scheduling-machine";
import type { CpuAlgorithm, CpuProcessInput, CpuRunOp } from "../scheduling.types";

const TEXTBOOK: CpuProcessInput[] = [
  { id: "p1", label: "P1", arrival: 0, burst: 8, priority: 3 },
  { id: "p2", label: "P2", arrival: 1, burst: 4, priority: 1 },
  { id: "p3", label: "P3", arrival: 2, burst: 9, priority: 2 },
  { id: "p4", label: "P4", arrival: 3, burst: 5, priority: 4 },
];

const run = (algorithm: CpuAlgorithm, processes = TEXTBOOK, quantum = 2) =>
  schedulingMachine.apply(schedulingMachine.initial(), { type: "run", algorithm, quantum, processes } satisfies CpuRunOp);

const kinds = (steps: { kind: string }[]) => steps.map((s) => s.kind);

/** Deterministic PRNG so fuzz failures reproduce exactly. */
function mulberry32(seed: number) {
  return () => {
    seed |= 0; seed = (seed + 0x6d2b79f5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

describe("scheduling machine — golden traces", () => {
  it("FCFS matches the hand-computed textbook schedule", () => {
    const { steps, endState } = run("FCFS");
    expect(endState.segments.map((s) => `${s.label}:${s.start}-${s.end}`)).toEqual([
      "P1:0-8", "P2:8-12", "P3:12-21", "P4:21-26",
    ]);
    expect(endState.avgWaiting).toBeCloseTo(8.75);
    expect(endState.avgTurnaround).toBeCloseTo(15.25);
    expect(kinds(steps)).toContain("sched.summary");
    expect(steps.at(-1)!.narration.title).toBe("Schedule complete");
  });
  it("SJF picks the shortest ready burst (avg waiting 7.75 on the same input)", () => {
    const { endState } = run("SJF");
    expect(endState.segments.map((s) => s.label)).toEqual(["P1", "P2", "P4", "P3"]);
    expect(endState.avgWaiting).toBeCloseTo(7.75);
  });
  it("SRTF preempts P1 when P2 arrives with a shorter burst", () => {
    const { steps, endState } = run("SRTF");
    expect(kinds(steps)).toContain("sched.preempt");
    expect(endState.segments.map((s) => s.label)).toEqual(["P1", "P2", "P4", "P1", "P3"]);
    const doneOrder = endState.processes
      .filter((p) => p.completion !== null)
      .sort((a, b) => a.completion! - b.completion!)
      .map((p) => p.label);
    expect(doneOrder).toEqual(["P2", "P4", "P1", "P3"]);
  });
  it("RR never grants a slice longer than the quantum", () => {
    const { endState } = run("RR", TEXTBOOK, 2);
    for (const seg of endState.segments) {
      if (seg.processId !== null) expect(seg.end - seg.start).toBeLessThanOrEqual(2);
    }
    expect(kinds(run("RR", TEXTBOOK, 2).steps)).toContain("sched.preempt");
  });
  it("Priority dispatches the smallest priority number first among ready", () => {
    const { endState } = run("PRIORITY");
    // P1 starts alone at t=0; at t=8 ready = P2(pri1), P3(pri2), P4(pri4) -> P2, P3, P4.
    expect(endState.segments.map((s) => s.label)).toEqual(["P1", "P2", "P3", "P4"]);
  });
  // Lab 4 worked example, verbatim: J1(0,4) J2(1,8) J3(3,2) J4(10,6) J5(12,5), CS cost 1.
  const LAB_JOBS: CpuProcessInput[] = [
    { id: "j1", label: "J1", arrival: 0, burst: 4, priority: 2 },
    { id: "j2", label: "J2", arrival: 1, burst: 8, priority: 2 },
    { id: "j3", label: "J3", arrival: 3, burst: 2, priority: 2 },
    { id: "j4", label: "J4", arrival: 10, burst: 6, priority: 2 },
    { id: "j5", label: "J5", arrival: 12, burst: 5, priority: 2 },
  ];
  const labRun = (algorithm: CpuAlgorithm, quantum = 3) =>
    schedulingMachine.apply(schedulingMachine.initial(), {
      type: "run", algorithm, quantum, processes: LAB_JOBS, contextSwitch: 1,
    });
  it("Lab 4 FCFS with CS=1 reproduces the lab chart and averages (4 switches, 6.8 / 11.8)", () => {
    const { steps, endState } = labRun("FCFS");
    const chart = endState.segments.map((s) => `${s.label}:${s.start}-${s.end}`).join(" ");
    expect(chart).toBe("J1:0-4 CS:4-5 J2:5-13 CS:13-14 J3:14-16 CS:16-17 J4:17-23 CS:23-24 J5:24-29");
    expect(endState.contextSwitchCount).toBe(4);
    expect(endState.segments.filter((segment) => segment.variant === "context-switch")).toHaveLength(4);
    expect(endState.avgWaiting).toBeCloseTo(6.8);
    expect(endState.avgTurnaround).toBeCloseTo(11.8);
    expect(endState.cpuUtilization).toBeCloseTo(25 / 29);
    expect(kinds(steps).filter((k) => k === "sched.context-switch")).toHaveLength(4);
    expect(steps.at(-1)!.narration.body).toContain("4 context switches");
  });
  it("Lab 4 RR q=3 with CS=1 reproduces the lab chart (9 switches, 12.6 / 17.6)", () => {
    const { steps, endState } = labRun("RR", 3);
    const runs = endState.segments.filter((s) => s.processId !== null).map((s) => `${s.label}:${s.start}-${s.end}`);
    expect(runs).toEqual([
      "J1:0-3", "J2:4-7", "J3:8-10", "J1:11-12", "J2:13-16",
      "J4:17-20", "J5:21-24", "J2:25-27", "J4:28-31", "J5:32-34",
    ]);
    expect(endState.contextSwitchCount).toBe(9);
    expect(endState.avgWaiting).toBeCloseTo(12.6);
    expect(endState.avgTurnaround).toBeCloseTo(17.6);
    expect(kinds(steps).filter((k) => k === "sched.context-switch")).toHaveLength(9);
  });
  it("Lab 4 RR rule: a job arriving at quantum expiry queues BEFORE the preempted job", () => {
    // J3 arrives at t=3 exactly when J1's quantum ends; lab order is J2, J3, J1.
    const { endState } = labRun("RR", 3);
    const j3FirstRun = endState.segments.find((s) => s.label === "J3")!;
    const j1SecondRun = endState.segments.filter((s) => s.label === "J1")[1]!;
    expect(j3FirstRun.start).toBeLessThan(j1SecondRun.start);
  });
  it("empty input yields an explanation step, not a crash or NaN metrics", () => {
    const { steps, endState } = run("FCFS", []);
    expect(kinds(steps)).toEqual(["sched.start", "sched.empty"]);
    expect(endState.metrics).toBeNull();
  });
});

describe("scheduling machine — fuzz conservation", () => {
  const algos: CpuAlgorithm[] = ["FCFS", "SJF", "SRTF", "RR", "PRIORITY"];
  for (const algo of algos) {
    it(`${algo}: segments tile the axis, bursts are conserved, metrics are consistent`, () => {
      const rand = mulberry32(42);
      for (let trial = 0; trial < 12; trial++) {
        const n = 1 + Math.floor(rand() * 5);
        const procs: CpuProcessInput[] = Array.from({ length: n }, (_, i) => ({
          id: `p${i + 1}`, label: `P${i + 1}`,
          arrival: Math.floor(rand() * 6), burst: 1 + Math.floor(rand() * 9), priority: Math.floor(rand() * 5),
        }));
        const { endState } = run(algo, procs, 1 + Math.floor(rand() * 3));
        // CPU segments are contiguous from first start to makespan (idle included).
        const segs = [...endState.segments].sort((a, b) => a.start - b.start);
        for (let i = 1; i < segs.length; i++) expect(segs[i].start).toBe(segs[i - 1].end);
        // Every process executes exactly its burst, completes at its last segment end.
        for (const p of procs) {
          const mine = endState.segments.filter((s) => s.processId === p.id);
          expect(mine.reduce((a, s) => a + (s.end - s.start), 0)).toBe(p.burst);
          const state = endState.processes.find((x) => x.id === p.id)!;
          expect(state.completion).toBe(Math.max(...mine.map((s) => s.end)));
          expect(state.firstStart!).toBeGreaterThanOrEqual(p.arrival);
        }
        for (const m of endState.metrics!) {
          expect(m.waiting).toBeGreaterThanOrEqual(0);
          const p = procs.find((x) => x.id === m.id)!;
          expect(m.turnaround).toBe(m.waiting + p.burst);
        }
        expect(endState.done).toBe(true);
      }
    });
  }
});
