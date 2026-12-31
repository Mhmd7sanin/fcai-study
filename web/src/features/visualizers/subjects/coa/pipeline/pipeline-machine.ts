/**
 * 5-stage pipeline wave machine (CAO Ch 4.5–4.7).
 * Schedules IF/ID/EX/MEM/WB per instruction with EX forwarding for ALU
 * producers and a one-bubble stall for load-use hazards.
 * Pure function: instruction list in, cycle-by-cycle steps out.
 */
import { draft, type OpResult, type StepDraft, type VizMachine } from "../../../core/step.types";
import type { TimelineLane } from "../../../core/renderers/renderer.types";

export type InstrType = "ALU" | "LOAD" | "STORE" | "BRANCH";
export interface PipelineInstr { id: string; label: string; type: InstrType; reads: string[]; writes: string[] }
export interface PipelineRunOp { type: "run"; instructions: PipelineInstr[] }

interface Scheduled extends PipelineInstr {
  IF: number; ID: number; EX: number; MEM: number; WB: number; stall: number;
  /** Distance-1 (EX/MEM) and distance-2 (MEM/WB) forwarded operands. */
  forwards: { reg: string; from: string; via: "EX/MEM" | "MEM/WB" }[];
  /** Distance-3 reads served by the register file (write 1st half / read 2nd half, Lec. 10). */
  halfCycle: { reg: string; from: string }[];
  bubbleFrom: string | null;
}

export interface PipelineState {
  scheduled: Scheduled[];
  currentCycle: number;
  totalCycles: number;
  bubbles: number;
  forwards: number;
  lanes: TimelineLane[];
  done: boolean;
}

function schedule(list: PipelineInstr[]): { scheduled: Scheduled[]; bubbles: number; forwards: number } {
  let delay = 0;
  let bubbles = 0;
  let forwards = 0;
  const producer = new Map<string, Scheduled>();
  const scheduled: Scheduled[] = [];

  for (let i = 0; i < list.length; i++) {
    const ins = list[i];
    const IF = i + 1 + delay;
    const ID = IF + 1;
    let EX = ID + 1;
    let stall = 0;
    let bubbleFrom: string | null = null;
    const fwd: Scheduled["forwards"] = [];
    const halfCycle: Scheduled["halfCycle"] = [];

    for (const reg of ins.reads) {
      const p = producer.get(reg);
      if (!p) continue;
      if (p.type === "LOAD") {
        const need = p.MEM + 1; // load data ready after MEM; consumer EX must be >= need
        if (EX < need) {
          stall = Math.max(stall, need - EX);
          bubbleFrom = p.label;
        }
      } else {
        // Lecture 10 distance model: EX distance 1 -> EX/MEM forward,
        // 2 -> MEM/WB forward, 3 -> register file (WB write 1st half,
        // ID read 2nd half) needs neither forwarding nor a stall.
        const distance = EX - p.EX;
        if (distance === 1) { fwd.push({ reg, from: p.label, via: "EX/MEM" }); forwards += 1; }
        else if (distance === 2) { fwd.push({ reg, from: p.label, via: "MEM/WB" }); forwards += 1; }
        else if (distance === 3) { halfCycle.push({ reg, from: p.label }); }
      }
    }
    if (stall > 0) {
      bubbles += stall;
      delay += stall;
      EX += stall;
    }
    const MEM = EX + 1;
    const WB = MEM + 1;
    const item: Scheduled = { ...ins, IF, ID, EX, MEM, WB, stall, forwards: fwd, halfCycle, bubbleFrom };
    scheduled.push(item);
    for (const w of ins.writes) producer.set(w, item);
  }
  return { scheduled, bubbles, forwards };
}

import { lanesUpTo } from "./pipeline-lanes";
import { whyForCycle } from "./pipeline-text";

export const pipelineMachine: VizMachine<PipelineState, PipelineRunOp> = {
  initial: () => ({ scheduled: [], currentCycle: 0, totalCycles: 0, bubbles: 0, forwards: 0, lanes: [], done: false }),
  apply(_from, op) {
    const { scheduled, bubbles, forwards } = schedule(op.instructions);
    const totalCycles = scheduled.reduce((m, s) => Math.max(m, s.WB), 0);
    const steps: StepDraft<PipelineState>[] = [];
    const base: PipelineState = {
      scheduled, currentCycle: 0, totalCycles, bubbles, forwards, lanes: lanesUpTo(scheduled, 0), done: false,
    };
    if (scheduled.length === 0) {
      steps.push(draft({
        kind: "pipe.empty", state: base, weight: 1,
        narration: { title: "No instructions yet", body: "Add at least one instruction (or pick a preset), then press Run to watch it flow through IF → ID → EX → MEM → WB." },
      }));
      return { steps, endState: base } satisfies OpResult<PipelineState>;
    }

    for (let cycle = 1; cycle <= totalCycles; cycle++) {
      const lanes = lanesUpTo(scheduled, cycle);
      const events: string[] = [];
      const highlight: string[] = [];
      for (const s of scheduled) {
        if (s.IF === cycle) { events.push(`fetch ${s.label}`); highlight.push(`${s.id}-IF`); }
        if (s.stall > 0 && cycle > s.ID && cycle < s.EX) {
          events.push(`${s.label} stalls — it needs a load result from ${s.bubbleFrom} that is not ready yet; a bubble is inserted`);
          highlight.push(`${s.id}-bubble`);
        }
        if (s.EX === cycle && s.forwards.length > 0) {
          for (const f of s.forwards) events.push(`forward (bypass) ${f.reg} from ${f.from} via the ${f.via} pipeline register straight into ${s.label}'s EX input — no stall needed`);
          highlight.push(`${s.id}-EX`);
        }
        if (s.ID === cycle && s.halfCycle.length > 0) {
          for (const h of s.halfCycle) events.push(`${s.label} reads ${h.reg} in ID (second half) while ${h.from} writes it in WB (first half) — the register file handles it, no forwarding and no stall`);
          highlight.push(`${s.id}-ID`);
        }
        if (s.WB === cycle) events.push(`${s.label} writes back`);
      }
      const title = events[0] ? `Cycle ${cycle}: ${events[0].split(";")[0]}` : `Cycle ${cycle}`;
      steps.push(draft({
        kind: "pipe.cycle", weight: highlight.some((h) => h.endsWith("bubble")) ? 1.6 : 1.1,
        state: { ...base, currentCycle: cycle, lanes }, highlight,
        narration: {
          title: title.length > 64 ? title.slice(0, 61) + "…" : title,
          body: events.length ? events.join(". ") + "." : `Cycle ${cycle} passes with every stage busy.`,
          why: whyForCycle(events),
        },
      }));
    }

    const cpi = totalCycles / scheduled.length;
    const finalState: PipelineState = { ...base, currentCycle: totalCycles, lanes: lanesUpTo(scheduled, totalCycles), done: true };
    steps.push(draft({
      kind: "pipe.summary", state: finalState, weight: 1.6,
      narration: {
        title: "Pipeline drained",
        body: `${scheduled.length} instructions finished in ${totalCycles} cycles (CPI ${cpi.toFixed(2)}), with ${bubbles} stall bubble(s) and ${forwards} forwarded operand(s). Without hazards a 5-stage pipeline approaches CPI 1 — stalls are what keep real CPI above it.`,
        why: "Ideal CPI 1 ignores the pipeline fill time (the diagonal ramp at the start). Exam answers usually separate fill from steady-state throughput.",
      },
    }));
    return { steps, endState: finalState } satisfies OpResult<PipelineState>;
  },
};
