/**
 * Timeline-lane derivation for the pipeline machine: clips each
 * instruction's stage occupancy to the cycles played so far.
 */
import type { TimelineLane } from "../../../core/renderers/renderer.types";
import { toneFor, type VizTone } from "../../../core/color-roles";
import type { PipelineInstr } from "./pipeline-machine";

export interface ScheduledInstr extends PipelineInstr {
  IF: number; ID: number; EX: number; MEM: number; WB: number; stall: number;
}

export function lanesUpTo(scheduled: ScheduledInstr[], cycle: number): TimelineLane[] {
  return scheduled.map((s, idx) => {
    const tone: VizTone = toneFor(idx);
    const segments: TimelineLane["segments"][number][] = [];
    const shown = (from: number, to: number, label: string, t: VizTone = tone, suffix = "") => {
      if (from > cycle) return;
      segments.push({ id: `${s.id}-${label}${suffix}`, start: from, end: Math.min(to, cycle + 1), label, tone: t });
    };
    shown(s.IF, s.IF + 1, "IF");
    shown(s.ID, s.ID + 1, "ID");
    if (s.stall > 0) shown(s.ID + 1, s.EX, "bubble", "rust");
    shown(s.EX, s.EX + 1, "EX");
    shown(s.MEM, s.MEM + 1, "MEM");
    shown(s.WB, s.WB + 1, "WB");
    return { id: s.id, label: s.label, segments };
  });
}

