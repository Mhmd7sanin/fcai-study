# Subject Spec — Operating Systems (`os`, CS341)

> Canonical chapter map: [`../04-os-visualization-map.md`](../04-os-visualization-map.md)
> (includes the shipped-viz source-fidelity audit).

## Source inventory (doc 01 §0 — verified 2026-12-31)

| Source | Location | Notes |
|---|---|---|
| Syllabus txt | `subjects/os/Exam syllabus.txt` | **Scope authority.** Ch 6 includes *multilevel queue* (JSON excludes §6.4 — follow the txt); Ch 9 includes LFU/MFU, page buffering, working-set model, page-fault frequency; Ch 8 lists base/limit, binding, MMU, EAT, hashed + inverted page tables beyond JSON sections |
| Textbook | `subjects/os/Book/Abraham Silberschatz-Operating System Concepts (9th,2012.12).pdf` | **9th edition** — section numbers/examples are 9th-ed, not 10th |
| Chapter slides | `subjects/os/chapters/Chapter {1,2,3,5,6,8,9}…pdf` | "Modified By Dr. Khaled Wassif" |
| Labs | `subjects/os/labs/` Lab 1 Linux, Lab 2 Threads, Lab 3 Synchronization, Lab 4 CPU Scheduling, Lab 5–6 Memory Management | Lab 4: criteria formulas, priority/aging, RR quantum; Lab 5: first/best/worst-fit holes; Lab 6: binding/MMU/paging simulator pointer |
| Study guides | `scripts/study-guide-generation/typst/os/os-ch{1,2,3,5,6,8,9}-*.typ` | prof-aligned worked examples (EAT numbers, process-state triggers, scheduling tables) |
| Question bank | `data/questions/os/` | exam phrasing ("average waiting time = …") |

## Naming/parameter anchors (verbatim from sources)

- Scheduling set = FCFS · SJF · SRTF · Priority · RR (+ Multilevel Queue per txt).
  No HRRN and **no "ACS" algorithm** anywhere in slides/guide/bank/labs
  (searched 2026-12-31) → out of scope. **CS = context-switch overhead**
  (Lab 4 cost charged per job change), not an algorithm.
- Canonical worked sets (presets + goldens): guide §6.3 five processes
  (P1 0/7/p3, P2 1/4/p1, P3 2/1/p4, P4 3/4/p2, P5 4/3/p5); Lab 4 q=10
  (all arrive 0, bursts 10/29/3/7/12 → FCFS 28, SJF 13, RR 23);
  Lab 4 CS example J1–J5 with CS=1.
- Priority: smallest integer = highest priority; starvation fix = aging (Lab 4).
- Criteria: turnaround = completion − arrival = waiting + burst;
  waiting = start − arrival (single-run); response = first-run − arrival.
- **Aging applies to Priority scheduling only** (Lab 4 starvation fix).
  **RR has no aging interval** — its only interval is the quantum; the guide
  §6.3.4 states every process is served within (n−1)q so RR cannot starve.
  Do not add an aging control to RR.
- **Context switching (Lab 4, verbatim rules):** a CS costs the given
  overhead (example = 1 unit) and happens every time the CPU moves
  from one job to a *different* job; the first job needs no switch;
  a job's finish time is when its last instruction runs (the following
  switch belongs to the next job); waiting includes CS time;
  RR tie rule: a job arriving at quantum expiry queues *before* the
  preempted job. Lab comparison metrics: #context switches, total time,
  CPU utilization, avg waiting, avg turnaround.
  (Shipped: CS segments + count/utilization in the scheduling player.)
- Process triggers (Fig. 3.2): Admitted · Scheduler dispatch · Interrupt ·
  I/O or event wait · I/O or event completion · Exit.
- Paging: (p, d) split; TLB hit/miss + EAT = α(t_TLB + t_mem) + (1−α)(t_TLB + 2·t_mem),
  book numbers t_mem = 100 ns, t_TLB = 20 ns, α = 0.80 → 140 ns.
- Page replacement (future viz, per txt): FIFO · Optimal · LRU · Second Chance ·
  LFU · MFU (+ page buffering, frame allocation policies).

## Shipped visualizers

- `subjects/os/cpu-scheduling/` (under `web/src/features/visualizers/subjects/os/`).

**Removed from the product at owner request (2026-12-31):** the interactive
`process-states` and `paging` players were deleted (folders, registry rows,
loader entries, routes and E2E specs). Their chapter specs and the
source-fidelity anchors above are retained here and in
[`../04-os-visualization-map.md`](../04-os-visualization-map.md) so they can be
rebuilt later without re-research. The **static** `os-process-states` and
`os-paging` fence diagrams in `web/src/components/ui/diagram/os-diagrams.tsx`
are unrelated and remain in use by question explanations.
