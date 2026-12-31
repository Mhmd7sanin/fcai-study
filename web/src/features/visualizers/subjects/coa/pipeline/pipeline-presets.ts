/** Preset instruction sequences for the pipeline visualizer. */
import type { PipelineInstr } from "./pipeline-machine";

export const PIPELINE_PRESETS: { name: string; blurb: string; instructions: PipelineInstr[] }[] = [
  {
    name: "No dependencies", blurb: "Four independent ALU ops — watch the perfect diagonal",
    instructions: [
      { id: "i1", label: "add $t0,$t1,$t2", type: "ALU", reads: ["$t1", "$t2"], writes: ["$t0"] },
      { id: "i2", label: "sub $t3,$t4,$t5", type: "ALU", reads: ["$t4", "$t5"], writes: ["$t3"] },
      { id: "i3", label: "and $t6,$t7,$s0", type: "ALU", reads: ["$t7", "$s0"], writes: ["$t6"] },
      { id: "i4", label: "or $s1,$s2,$s3", type: "ALU", reads: ["$s2", "$s3"], writes: ["$s1"] },
    ],
  },
  {
    name: "ALU forwarding", blurb: "Each result feeds the next instruction — forwarded, no stalls",
    instructions: [
      { id: "i1", label: "add $t0,$t1,$t2", type: "ALU", reads: ["$t1", "$t2"], writes: ["$t0"] },
      { id: "i2", label: "sub $t3,$t0,$t4", type: "ALU", reads: ["$t0", "$t4"], writes: ["$t3"] },
      { id: "i3", label: "and $t5,$t3,$t6", type: "ALU", reads: ["$t3", "$t6"], writes: ["$t5"] },
    ],
  },
  {
    name: "Load-use stall", blurb: "The add needs the load's value — exactly one bubble appears",
    instructions: [
      { id: "i1", label: "lw $t0,0($s0)", type: "LOAD", reads: ["$s0"], writes: ["$t0"] },
      { id: "i2", label: "add $t1,$t0,$t2", type: "ALU", reads: ["$t0", "$t2"], writes: ["$t1"] },
      { id: "i3", label: "sub $t3,$t4,$t5", type: "ALU", reads: ["$t4", "$t5"], writes: ["$t3"] },
    ],
  },
];
