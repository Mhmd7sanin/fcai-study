import { describe, expect, it } from "vitest";
import { pipelineMachine, type PipelineInstr } from "../pipeline-machine";
import { PIPELINE_PRESETS } from "../pipeline-presets";

const run = (instructions: PipelineInstr[]) =>
  pipelineMachine.apply(pipelineMachine.initial(), { type: "run", instructions });

describe("pipeline machine — golden presets", () => {
  it("independent ALU ops: perfect diagonal, 4 instructions in 8 cycles", () => {
    const { steps, endState } = run(PIPELINE_PRESETS[0].instructions);
    expect(endState.totalCycles).toBe(8);
    expect(endState.bubbles).toBe(0);
    expect(endState.forwards).toBe(0);
    for (const s of endState.scheduled) {
      expect(s.IF).toBeLessThan(s.ID);
      expect(s.ID).toBeLessThan(s.EX);
      expect(s.EX).toBeLessThan(s.MEM);
      expect(s.MEM).toBeLessThan(s.WB);
      expect(s.WB - s.IF).toBe(4);
    }
    expect(steps.at(-1)!.kind).toBe("pipe.summary");
    expect(steps.at(-1)!.narration.body).toMatch(/CPI 2\.00/);
  });

  it("ALU forwarding chain: results forwarded, zero bubbles, done in 7 cycles", () => {
    const { steps, endState } = run(PIPELINE_PRESETS[1].instructions);
    expect(endState.totalCycles).toBe(7);
    expect(endState.bubbles).toBe(0);
    expect(endState.forwards).toBe(2);
    expect(steps.some((s) => s.narration.body.includes("forward (bypass) $t0"))).toBe(true);
    expect(steps.some((s) => s.kind === "pipe.cycle" && s.highlight.some((h) => h.endsWith("bubble")))).toBe(false);
  });

  it("load-use: exactly one bubble and the dependent instruction slips by one cycle", () => {
    const { steps, endState } = run(PIPELINE_PRESETS[2].instructions);
    expect(endState.bubbles).toBe(1);
    expect(endState.totalCycles).toBe(8);
    const consumer = endState.scheduled[1];
    expect(consumer.stall).toBe(1);
    expect(consumer.EX).toBe(consumer.ID + 2);
    expect(steps.some((s) => s.narration.body.includes("bubble is inserted"))).toBe(true);
    expect(steps.some((s) => s.highlight.some((h) => h.endsWith("bubble")))).toBe(true);
  });

  it("a load feeding an instruction two places later needs no stall", () => {
    const ins: PipelineInstr[] = [
      { id: "i1", label: "lw $t0,0($s0)", type: "LOAD", reads: ["$s0"], writes: ["$t0"] },
      { id: "i2", label: "sub $t3,$t4,$t5", type: "ALU", reads: ["$t4", "$t5"], writes: ["$t3"] },
      { id: "i3", label: "add $t1,$t0,$t2", type: "ALU", reads: ["$t0", "$t2"], writes: ["$t1"] },
    ];
    const { endState } = run(ins);
    expect(endState.bubbles).toBe(0);
    expect(endState.scheduled[2].EX).toBe(5); // load MEM was cycle 4 -> ready at 5, exactly in time
  });

  it("distance-3 RAW reads the register file half-cycle trick — no forwarding, no stall (Lecture 10)", () => {
    const ins: PipelineInstr[] = [
      { id: "i1", label: "add $t0,$t1,$t2", type: "ALU", reads: ["$t1", "$t2"], writes: ["$t0"] },
      { id: "i2", label: "sub $t3,$t4,$t5", type: "ALU", reads: ["$t4", "$t5"], writes: ["$t3"] },
      { id: "i3", label: "and $t6,$t7,$s0", type: "ALU", reads: ["$t7", "$s0"], writes: ["$t6"] },
      { id: "i4", label: "or $t7,$t0,$s1", type: "ALU", reads: ["$t0", "$s1"], writes: ["$t7"] },
    ];
    const { steps, endState } = run(ins);
    expect(endState.bubbles).toBe(0);
    expect(endState.forwards).toBe(0); // distance 3 needs no forwarding
    expect(endState.scheduled[3].halfCycle).toEqual([{ reg: "$t0", from: "add $t0,$t1,$t2" }]);
    expect(steps.some((s) => s.narration.body.includes("second half"))).toBe(true);
  });

  it("distance-2 RAW forwards via MEM/WB (Lecture 10)", () => {
    const ins: PipelineInstr[] = [
      { id: "i1", label: "add $t0,$t1,$t2", type: "ALU", reads: ["$t1", "$t2"], writes: ["$t0"] },
      { id: "i2", label: "sub $t3,$t4,$t5", type: "ALU", reads: ["$t4", "$t5"], writes: ["$t3"] },
      { id: "i3", label: "and $t6,$t0,$s0", type: "ALU", reads: ["$t0", "$s0"], writes: ["$t6"] },
    ];
    const { steps, endState } = run(ins);
    expect(endState.forwards).toBe(1);
    expect(endState.scheduled[2].forwards).toEqual([{ reg: "$t0", from: "add $t0,$t1,$t2", via: "MEM/WB" }]);
    expect(steps.some((s) => s.narration.body.includes("MEM/WB"))).toBe(true);
  });

  it("empty program yields a single guidance step", () => {
    const { steps, endState } = run([]);
    expect(steps).toHaveLength(1);
    expect(steps[0].kind).toBe("pipe.empty");
    expect(endState.totalCycles).toBe(0);
  });

  it("lanes only contain stage segments that have started by the current cycle", () => {
    const { steps } = run(PIPELINE_PRESETS[0].instructions);
    for (const step of steps) {
      if (step.kind !== "pipe.cycle") continue;
      for (const lane of step.state.lanes) {
        for (const seg of lane.segments) {
          expect(seg.start).toBeLessThanOrEqual(step.state.currentCycle);
          expect(seg.end).toBeLessThanOrEqual(step.state.currentCycle + 1);
        }
      }
    }
  });
});
