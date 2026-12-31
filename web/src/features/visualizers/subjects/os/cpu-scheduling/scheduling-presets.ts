/**
 * Preset process tables — the prof's own worked sets, verbatim:
 * Lab 4 CS example (J1–J5), Lab 4 q=10 example, Ch 6 guide §6.3 five-process
 * comparison set (P1 0/7/pri3, P2 1/4/1, P3 2/1/4, P4 3/4/2, P5 4/3/5),
 * Silberschatz §6.3.2 four-process set, and the convoy-effect set.
 */
import type { SchedulingPreset } from "./scheduling-editor";
import type { CpuProcessInput } from "./scheduling.types";

const LAB4_JOBS: CpuProcessInput[] = [
  { id: "j1", label: "J1", arrival: 0, burst: 4, priority: 2 },
  { id: "j2", label: "J2", arrival: 1, burst: 8, priority: 2 },
  { id: "j3", label: "J3", arrival: 3, burst: 2, priority: 2 },
  { id: "j4", label: "J4", arrival: 10, burst: 6, priority: 2 },
  { id: "j5", label: "J5", arrival: 12, burst: 5, priority: 2 },
];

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

export const SCHEDULING_PRESETS: SchedulingPreset[] = [
  { name: "Lab 4 example (CS=1)", processes: LAB4_JOBS, contextSwitch: 1, algorithm: "FCFS" },
  { name: "Guide set §6.3", processes: GUIDE_SET, contextSwitch: 0, algorithm: "FCFS" },
  { name: "Lab 4 q=10 example", processes: LAB_Q10, contextSwitch: 0, algorithm: "FCFS", quantum: 10 },
  {
    name: "Textbook mix",
    processes: [
      { id: "p1", label: "P1", arrival: 0, burst: 8, priority: 3 },
      { id: "p2", label: "P2", arrival: 1, burst: 4, priority: 1 },
      { id: "p3", label: "P3", arrival: 2, burst: 9, priority: 2 },
      { id: "p4", label: "P4", arrival: 3, burst: 5, priority: 4 },
    ],
  },
  {
    name: "Convoy effect",
    processes: [
      { id: "p1", label: "P1", arrival: 0, burst: 24, priority: 2 },
      { id: "p2", label: "P2", arrival: 1, burst: 3, priority: 2 },
      { id: "p3", label: "P3", arrival: 2, burst: 3, priority: 2 },
    ],
  },
];
