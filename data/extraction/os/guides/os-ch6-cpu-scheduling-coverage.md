# Chapter 6 — CPU Scheduling: coverage notes

Companion to `data/study-guides/os/pdfs/os-ch6-cpu-scheduling.pdf` (21 A4 pages at last compile; source `scripts/study-guide-generation/typst/os/os-ch6-cpu-scheduling.typ`).
Heading order: `== 6.1 Basic Concepts` → `== 6.2 Scheduling Criteria` → `== 6.3 Scheduling Algorithms` → `== 6.5 Multiple-Processor Scheduling` → `== 6.8 Algorithm Evaluation` → `== Exam focus`. Sections 6.4 (Thread Scheduling), 6.6 (Real-Time CPU Scheduling) and 6.7 (Operating-System Examples) are out of syllabus and appear only as a one-line note between §6.3 and §6.5. Template: `lib/guide.typ` components plus the OS helpers in `lib/os.typ` (`os-guide-doc`, `diagram`, `gantt`, `obox`, `harr`, `varr`, `data-table`); the shared library was not modified.

## Sources used

- **Textbook:** Silberschatz, Galvin & Gagne, *Operating System Concepts*, 9th ed. — §6.1 pp. 261–265 (Figures 6.1–6.2), §6.2 pp. 265–266, §6.3 pp. 266–276 (subsections 6.3.1–6.3.6; Figures 6.6–6.7), §6.5 pp. 278–283 (Figures 6.9 NUMA, 6.10 memory stall, 6.11 multithreaded multicore), §6.8 pp. 300–304 (Figure 6.25).
- **Lecture 05 — CPU Scheduling** (`Chapter 6 - CPU Scheduling (1)`): slides 4–7 (deck labels 6.4–6.7) CPU–I/O burst cycle, histogram, CPU scheduler, dispatcher; 8–9 (6.8–6.9) scheduling criteria; 11–28 (6.11–6.28) FCFS, SJF/SRTF, priority and RR examples; 29–33 (6.29–6.33) multilevel and feedback queues; 34–36 (6.34–6.36) multiple processors, NUMA and load balancing; 37–44 (6.37–6.44) algorithm evaluation. The deck stops at slide 36 and has **no slides for §6.5.4 multicore/multithreading** — that material is from the 9e book only. Slides for §6.4, §6.6 and §6.7 were skipped as out of syllabus.
- **Lab 4 — CPU Scheduling:** round-robin tie rule when a new process arrives at the instant a quantum expires (the arrival queues ahead of the preempted process), and the 1-unit context-switch overhead trace.
- **Past exams (paraphrased by topic and format, never reproduced verbatim):** Final 2023 Q2 #42–46, Q3.61–64, T/F #19–22; Final 2024 Q1 #1–8, Q2.1, Q2.3; Midterm 2026 Q1 #9–10, Q4. **Final 2025 is not cited** (unpublished; no content or question is drawn from it).

## Section-by-section coverage

### 6.1 Basic Concepts
- Why CPU scheduling: the basis of multiprogramming; one process per CPU at a time; scheduler chooses among ready processes to keep the CPU busy and make the system more productive.
- The CPU–I/O burst cycle: alternating CPU bursts and I/O bursts; process begins and ends on a CPU burst; many short bursts and few long ones; I/O-bound = many short CPU bursts, CPU-bound = few long bursts; a process leaves the CPU when it blocks for I/O or terminates.
- **Figure 1**: two-panel CPU–I/O burst diagram — process timeline (CPU burst → I/O burst → … → CPU) and skewed burst-length distribution (short/medium/long/very long bars) with the link to shortest-job policies.
- The CPU scheduler (short-term scheduler) and ready queue; the four circumstances in which scheduling occurs (running → waiting, running → ready, waiting → ready, termination).
- **Definition** — CPU scheduler, dispatcher (three jobs: switching context, switching to user mode, jumping to the proper user-program location) and dispatch latency.
- **Figure 2**: scheduling path — ready queue → CPU scheduler → dispatcher → CPU → event (I/O request, wait, quantum expiry, interrupt, fork/exit); dispatch-latency callout (context switch + user mode + jump) and return path back to the ready queue.
- **Table 1**: preemption points on the four transitions, nonpreemptive versus preemptive (running → ready and waiting → ready are choices only under preemption).
- **Definition** — preemptive versus nonpreemptive (cooperative) scheduling; shared-data race risk points back to Chapter 5; modern OSs preempt user processes.
- **Keypoint** — scheduler decision cost versus dispatcher overhead; a short quantum spends more time in the dispatcher.
- **Pitfall** — context switch ≠ dispatch latency; a nonpreemptive system still context-switches when a process blocks or terminates.
- Source note: textbook §6.1 pp. 261–265 (Figures 6.1–6.2); Lecture 05 slides 4–7 (labels 6.4–6.7).

### 6.2 Scheduling Criteria
- Why common measures are needed; algorithms are normally compared by the *average* value over the workload (the book also notes max/min and response-time variance).
- **Table 2**: five criteria — CPU utilization (40% light → 90%+ heavy; maximize), throughput (completed processes per time unit; maximize; total-time formula), turnaround time (completion − arrival = waiting + burst; minimize average), waiting time (turnaround − burst = start − arrival for a single run; minimize average), response time (first run − arrival; minimize average).
- **Keypoint** — waiting vs turnaround vs response; in one uninterrupted burst waiting = response = start − arrival; in a preemptive schedule response can be small while waiting is large.
- **Worked example (§6.2)** — reading the three measures off a Gantt chart for A (arrival 0, burst 5) and B (arrival 1, burst 2) under FCFS: inline Gantt, A/B per-process table, waiting B = 4, turnaround B = 6, averages 2 and 5.5.
- **Pitfall** — criterion confusions for T/F and MCQ (throughput is not single-process time; response stops at first run; waiting excludes the burst); average waiting = average turnaround − average burst (example: turnaround 14 with bursts 7, 5, 3, 3 → average burst 4.5 → waiting 9.5); policy trade-offs (quantum size, short-job preference).
- Source note: textbook §6.2 pp. 265–266; Lecture 05 slides 8–9 (labels 6.8–6.9).

### 6.3 Scheduling Algorithms
- Ready-queue implementation choices (FIFO, priority queue, tree, unordered linked list); every worked example uses the same five processes: **Table 4** — P1 (0, 7, prio 3), P2 (1, 4, prio 1), P3 (2, 1, prio 4), P4 (3, 4, prio 2), P5 (4, 3, prio 5), times in ms.
- Conventions stated up front: lower priority number = higher priority; ties broken by earlier arrival (FCFS); P1's burst 7 > last arrival 4, so no algorithm leaves the CPU idle and all schedules end at 19 ms.

#### 6.3.1 First-Come, First-Served (FCFS)
- Definition (FIFO queue, nonpreemptive, oldest-waiting first); **Figure 3** FCFS Gantt; **Table 5** FCFS per-process table (arrival, burst, start, completion, turnaround, waiting, response) with averages turnaround 11.00, waiting 7.20, response 7.20 ms and the sum check 36/5 and 55/5.
- **Worked example** — order matters in FCFS: all arrive at 0 with bursts 24, 3, 3; long job first gives average waiting 17 ms, short jobs first gives 3 ms.
- **The convoy effect** — definition; **Worked example** with L (0, 24) and A–D (1–4, bursts 2): FCFS Gantt and SRTF Gantt, inline comparison table (FCFS 19.60/26.00/19.60; SRTF 2.80/9.20/1.20; RR q = 2 4.40/10.80/2.80 — average waiting, turnaround, response) plus RR trace; average waiting changes sevenfold.
- **Pitfall** — FCFS not fair in the everyday sense, poor for interactive processes behind a CPU-bound job, no formal starvation but long waits and high variance.

#### 6.3.2 Shortest-Job-First (SJF) and Shortest-Remaining-Time-First (SRTF)
- SJF: next CPU burst shortest; FCFS tie-break; basic form nonpreemptive; **Definition** (shortest *next* burst, prediction not total remaining time).
- Why SJF is optimal: exchange argument for all processes available at the same time, nonpreemptive; the burst length cannot be known in advance, so it is predicted.
- **Definition** — exponential averaging: τ(n+1) = α·t(n) + (1 − α)·τ(n), limits α = 0 and α = 1, common α = 0.5; **Table 7** example with α = 0.5, τ1 = 10 and actual bursts 6, 4, 6, 4, 13, 13, 13 → predictions 10, 8, 6, 6, 5, 9, 11 → next predictions 8, 6, 6, 5, 9, 11, 12.
- **Figure 4** SJF Gantt (P1 7, P3 1, P5 3, P2 4, P4 4; P2/P4 tie broken by earlier arrival); **Table 8** SJF table with averages turnaround 10.00, waiting 6.20, response 6.20 ms; textbook all-at-once example (bursts 6, 8, 7, 3) SJF average waiting 7 vs FCFS 10.25 ms.
- **Keypoint** — SJF optimal only for minimum average waiting with all processes available and nonpreemptive; SRTF usually better with staggered arrivals; prediction error limits the optimum; long bursts can starve.
- **SRTF** (unnumbered `===` heading: the preemptive part of 9e §6.3.2, not a separate book subsection): compare a new arrival's burst with the running process's remaining time; preempt only if strictly smaller; **Definition**.
- **Worked example** — SRTF on the textbook four-process set P1 (0, 8), P2 (1, 4), P3 (2, 9), P4 (3, 5): blocks P1 0–1, P2 1–5, P4 5–10, P1 10–17, P3 17–26; waiting 9, 0, 15, 2 → average 6.5 ms vs nonpreemptive SJF 7.75 ms.
- **Figure 5** SRTF Gantt for the five-process set (P1 1, P2 1, P3 1, P2 3, P5 3, P4 4, P1 6); **Table 9** SRTF table with averages turnaround 8.00, waiting 4.20, response 1.60 ms; caption and prose state P1 is preempted at t = 1 and completes at 19.
- **Pitfall** — compare remaining times at every arrival; P1 preempted at 1 resumes at 13, P2 preempted at 2 resumes at 3; waiting = completion − arrival − burst; long-process starvation risk.

#### 6.3.3 Priority Scheduling
- Smaller number = higher priority (textbook convention); FCFS tie-break; nonpreemptive vs preemptive; internal vs external priorities; static vs dynamic.
- **Figure 6** nonpreemptive priority Gantt (P1 7, P2 4, P4 4, P3 1, P5 3); **Table 10** priority table (arrival, burst, priority, start, completion, turnaround, waiting, response) with averages turnaround 11.60, waiting 7.80, response 7.80 ms; P3 waits 13 ms for a 1 ms burst.
- Preemptive variant in prose: P2 preempts P1 at t = 1, P4 runs next when P2 ends at 5; Gantt P1:1, P2:4, P4:4, P1:6, P3:1, P5:3; averages turnaround 10.80, waiting 7.00, response 5.40 ms (also noted in Table 14 caption); cost — P1 delayed from 7 to 15.
- **Starvation and aging** — definition; **Worked example** aging a low-priority process PL (burst 2, priority 5) against H1–H10 (burst 2, priority 1, arrivals 0, 2, …, 18): without aging PL waits 20 ms and starves if the stream never ends; **Figure 7** two-row Gantt comparing no aging (w = 20) with aging (+1 priority every 4 time units → priority 1 at t = 16, ties H9, wins by earlier arrival, runs 16–18, w = 16); **Worked example** textbook aging: priority 127, +1 every 15 minutes → 127 × 15 = 1905 min = 31.75 h (≈ 32 h).
- **Pitfall** — two priority-number conventions; tie rule needed for preemptive priority; aging removes starvation.

#### 6.3.4 Round-Robin (RR)
- Definition: FCFS with preemption by a time quantum (time slice), typical quantum 10–100 ms, circular FIFO ready queue; four-step mechanics (dispatch for at most one quantum; burst < quantum releases CPU; longer burst interrupted, context-switched and put at the tail; new arrivals at the tail).
- **Keypoint** — large quantum ⇒ FCFS (FCFS is RR with an infinite quantum); tiny quantum ⇒ context-switch overhead dominates; every process gets the CPU within at most (n − 1)·q; no starvation.
- Lab 4 tie convention stated explicitly: at t = 2, new arrival P3 is queued ahead of the preempted P1.
- **Figure 8** RR q = 2 Gantt (11 slices: P1 2, P2 2, P3 1, P1 2, P4 2, P5 2, P2 2, P1 2, P4 2, P5 1, P1 1; P1 preempted at 2, 7 and 15); **Table 11** RR schedule with a "First run" column and averages turnaround 12.40, waiting 8.60, response 2.40 ms; comparison with FCFS (worse waiting/turnaround, much better response); q = 3 secondary result (waiting 9.60, turnaround 13.40, response 3.80) with its Gantt sequence.
- **Figure 9** RR mechanics: top — circular ready-queue snapshots at t = 0, 2, 4 (head/tail pills; P3 before P1; P2 moves to tail); bottom — quantum trade-off panels (too small / well chosen / too large).
- **Effect of the quantum size** — **Table 12** sweep on the five-process set: q = 1 → 8.00/11.80/1.20; q = 2 → 8.60/12.40/2.40; q = 3 → 9.60/13.40/3.80; q = 4 → 7.20/11.00/4.80; q ≥ 7 → 7.20/11.00/7.20 (waiting/turnaround non-monotonic because arrivals interact with slice boundaries; response grows steadily); prose illustrations — a 10 ms process needs 1 context switch with q = 6, 0 with q = 12 and 9 with q = 1; three 10 ms processes average turnaround 29 ms with q = 1 vs 20 ms with q = 10.
- **Worked example** — Lab 4 context-switch overhead: J1 (0, 4), J2 (1, 8), J3 (3, 2), J4 (10, 6), J5 (12, 5), context switch = 1 unit; FCFS trace (25 CPU + 4 CS = 29) vs RR q = 3 (25 CPU + 9 CS = 34); inline table — FCFS average waiting 6.80, turnaround 11.80, utilization 25/29 = 86.2%; RR q = 3 average waiting 12.60, turnaround 17.60, utilization 25/34 = 73.5%; ranking reverses once overhead is counted.
- **Pitfall** — quantum too large/small; use the last slice's completion for waiting and turnaround; apply the same-instant arrival rule consistently.
- Source note: textbook §6.3.1–6.3.4 pp. 266–273 (SRTF inside §6.3.2); Lecture 05 slides 11–28 (labels 6.11–6.28); Lab 4.

#### 6.3.5 Multilevel Queue Scheduling
- Separate queues with permanent process assignment at creation (foreground interactive RR vs background batch FCFS); scheduling between queues by fixed priority (foreground preempts background; batch can starve) or time slicing (e.g. 80% RR foreground / 20% FCFS background).
- **Figure 10** two-panel diagram: fixed priority between queues (foreground RR queue, background FCFS queue, CPU, starvation risk) and time slicing (80% RR / 20% FCFS shares).
- Textbook five-queue example (system, interactive, interactive editing, batch, student) and fixed-priority starvation in prose.
- **Pitfall** — processes cannot move between queues in multilevel queue scheduling (Midterm 2026 Q1 item); each queue may have its own algorithm; contrast with MFQ.

#### 6.3.6 Multilevel Feedback Queue Scheduling
- Processes may move between queues; the most flexible and most complex algorithm; the five configuration parameters (number of queues, algorithm per queue, upgrade/aging rule, demotion rule, entry queue); demotion of CPU-bound and promotion of waiting processes.
- **Figure 11** three-queue MFQ: Q0 RR q = 8 ms → Q1 RR q = 16 ms → Q2 FCFS; demotion arrows; promotion by aging; new processes enter Q0; CPU always runs the highest nonempty queue; narrative trace — a CPU-bound job reaches Q2 after 24 ms, short interactive jobs finish in Q0, approximating SJF/SRTF without knowing burst lengths.
- **Keypoint** — multilevel queue (fixed partition, no movement, possible starvation) versus MFQ (movement, aging, shortest-job approximation, many parameters, most complex).

#### Side-by-side comparison and scope note
- **Table 14** — all five algorithms on the five-process set: preempt? / average turnaround / waiting / response / starvation? / key property (FCFS 11.00, 7.20, 7.20; SJF 10.00, 6.20, 6.20; SRTF 8.00, 4.20, 1.60; priority nonpreemptive 11.60, 7.80, 7.80; RR q = 2 12.40, 8.60, 2.40); priority preemptive variant numbers in the caption; warning that the ranking is workload-dependent and the method (Gantt → completion − arrival → subtract burst) is what transfers.
- Source note: textbook §6.3.5–6.3.6 pp. 273–276 (Figures 6.6–6.7); Lecture 05 slides 29–33 (labels 6.29–6.33).
- One-line scope note: §6.4 Thread Scheduling, §6.6 Real-Time CPU Scheduling and §6.7 Operating-System Examples are outside the syllabus and are not covered.

### 6.5 Multiple-Processor Scheduling
- Why it is harder: which process *and* which processor; parallel throughput and simultaneous threads; where decisions are made, where a process may run, and how work is balanced.
- **Definition** — asymmetric multiprocessing (AMP: one master processor runs the kernel and schedules the others, which run only user code) vs symmetric multiprocessing (SMP: every processor self-schedules, from a shared queue or private per-processor queues).
- **Figure 12** AMP vs SMP two-panel diagram (master + CPUs 1–3 user code; shared/private ready queue + CPU 0–2 schedulers).
- Common ready queue vs per-processor queues; cache/migration trade-off.
- **Processor affinity** — warm cache and TLB; **Definition** soft affinity (OS preference, may migrate), hard affinity (process restricts itself to a subset, e.g. `sched_setaffinity`), NUMA (local memory faster, so affinity matters more).
- **Load balancing** — even work across processors; push migration (periodic task moves ready work off an overloaded CPU) and pull migration (idle CPU pulls a waiting task); both may be used (Linux); tension with affinity.
- **Figure 13** processor affinity and load balancing: per-CPU queues (CPU 0 overloaded with pinned P1, P2, P3; CPU 1 busy with P4; CPU 2 idle), push and pull migration boxes, tension callout.
- **Pitfall** — load balancing ≠ affinity (move vs keep); hard affinity forbids migration; a common queue balances automatically but affinity still matters.
- **Multicore processors and multithreaded cores** (book §6.5.4): several cores on one chip; each core's architectural state appears as a separate processor; faster and lower-power than separate chips, but cores share caches and memory bandwidth; memory stall (up to 50% of time waiting for memory); hardware threads (two or more per core) keep the core busy on stalls.
- Hardware threads appear to the OS as logical processors: dual-core, dual-threaded = 4 logical processors; UltraSPARC T3 16 cores × 8 hardware threads = 128 logical processors.
- **Figure 14** multicore and multithreading (after Figures 6.10–6.11): left — one dual-core, dual-threaded chip (Core 0 and Core 1, each with HW thread 0/1, registers/PC/L1/L2, shared L3, main memory; OS sees 4 logical processors); right — two hardware threads on one core over time (C compute and M memory-stall cycles interleaved; thread 1 computes while thread 0 stalls).
- **Table 15** — coarse-grained vs fine-grained (interleaved) multithreading: when each switches threads and the switching cost (pipeline flush vs small switching logic).
- Two levels of scheduling: OS chooses which software thread runs on each logical processor using any §6.3 algorithm; the core decides which hardware thread executes (UltraSPARC T3 round-robins its 8 hardware threads per core; dual-core Itanium keeps two hardware-managed threads per core with urgency 0–7, running the higher-urgency thread on a switch event).
- **Keypoint** — multicore = cores per chip; hardware multithreading = threads per core; logical processors = cores × hardware threads per core; a dual-threaded core hides memory stalls and improves utilisation but does not double compute power.
- **Pitfall** — hardware threads ≠ Chapter 4 software threads; multicore is not free speed-up (shared caches/memory bandwidth); affinity and load balancing count logical processors.
- Source note: textbook §6.5 pp. 278–283 (Figures 6.9–6.11); Lecture 05 slides 34–36 (labels 6.34–6.36; deck stops before §6.5.4, multicore material is book-only).

### 6.8 Algorithm Evaluation
- Selecting an algorithm: define the selection criteria first (e.g. maximize CPU utilization subject to response time ≤ 1 s; maximize throughput subject to average turnaround linear in total execution time), then evaluate candidates with one or more of four methods — deterministic modeling, queueing models, simulations, implementation — trading accuracy against cost and effort.
- **Figure 15** four-method spectrum: deterministic modeling and queueing models (analytic: fixed workload / arrival + service distributions → exact numbers or Little's law) → simulations (software model: random distributions or trace tape → performance statistics) → implementation (real OS → measured real performance); arrow from cheaper/faster/less realistic to costlier/slower/closer to reality/more accurate.
- **Table 16** — pros and cons of the four methods (how it works, advantages, disadvantages).
- **6.8.1 Deterministic modeling:** analytic evaluation on one fixed workload; **Worked example** — textbook workload P1–P5 all arriving at 0 with bursts 10, 29, 3, 7, 12 ms; **Figure 16** three Gantts (FCFS avg waiting 28 ms; nonpreemptive SJF order P3, P4, P1, P5, P2, avg 13 ms; RR q = 10 avg 23 ms) with the waiting-time arithmetic and the RR trace; simple/fast/exact for that workload but needs exact input and does not generalise.
- **6.8.2 Queueing models:** distributions of bursts and arrivals (often exponential, described by mean); computer as a network of servers (CPU + device queues); queueing-network analysis yields utilization, average queue length, average waiting time; **Definition** Little's formula n = λW (n = average queue length excluding the process in service, W = average waiting time, λ = average arrival rate), valid for any scheduling algorithm and arrival distribution; **Worked example** — 7 arrivals/s with 14 queued → W = 2 s; 4 arrivals/s with W = 3 s → n = 12; limits — only limited algorithms/distributions solvable, hard mathematics, tractable rather than realistic assumptions, approximate results.
- **6.8.3 Simulations:** software model with clock and statistics; distribution-driven (uniform, exponential, Poisson, empirical) or trace-driven (trace tape recorded from a real system); trace compares algorithms on the same real sequence; a distribution says nothing about the order of successive events; expensive in CPU, storage and design/debug effort.
- **6.8.4 Implementation:** the only completely accurate evaluation — code the algorithm into a real OS and measure real workloads; costs — coding, OS modification, user reaction; users adapt (splitting large processes if short jobs are favoured; behaving interactively if interactive processes are favoured); the book's 1-second terminal-use example and the programmer who writes a character every second to keep high priority; manager-tunable parameters (Solaris `dispadmin`) may not generalise.
- **Exam-note** — four-part plan for the 10-mark "evaluation methods" essay (Final 2024 Q2.1 style): set-up and criteria (≈1–2 marks); four methods with what/input/output/two pros and two cons each (≈6–7 marks); concrete details (fixed workload, trace tape, user adaptation); conclusion on accuracy vs cost (≈1 mark); emphasis that marks are in the pros and cons, not a bare list of names.
- Source note: textbook §6.8 pp. 300–304 (Figure 6.25); Lecture 05 slides 37–44 (labels 6.37–6.44).

### Exam focus
- One-paragraph framing: numerical scheduling problems (Gantt → average waiting/turnaround/response) plus conceptual MCQ/T-F and the evaluation-methods essay.
- Six-step checklist for any scheduling calculation: read the fine print (arrival, burst, priority direction, quantum, preemption, tie rule); draw the Gantt event by event; apply ties consistently (SRTF strictly shorter, Lab 4 RR arrival at quantum expiry); build the per-process table with T_turnaround = C − A, T_waiting = T_turnaround − B, T_response = S − A; average, label and show sums; sanity checks (waiting ≥ 0, response ≤ waiting, Σ turnaround = Σ C − Σ A, final completion = total bursts + idle gaps).
- **Pitfall** — seven common lost marks (turnaround mistaken for waiting; forgetting to preempt at arrivals; reversed priority direction; RR slice handling and same-instant arrivals; response from completion instead of first run; wrong divisor; Gantt without time labels).
- **Table 17** — exam question map with eight rows: Final 2023 Q3.61–64, Final 2024 Q2.3, Midterm 2026 Q4, Final 2024 Q2.1, Final 2023 Q2 #42–46 / Final 2024 Q1 #1–8, Final 2023 T/F #19–22, Midterm 2026 Q1 #9–10, Lab 4; each with what is asked and where to revise/strategy.
- **Keypoint** — one-line algorithm distinctions for T/F and MCQ (FCFS, SJF, SRTF, priority, RR, multilevel queue, MFQ, AMP/SMP, multicore/hardware multithreading).
- Source note: textbook §6.1–6.3, §6.5, §6.8 pp. 261–276, 278–283, 300–304; Lecture 05 slides 4–44; Lab 4; abbreviated exam references (paraphrased).

## Diagrams (16, all original Typst, captioned, referenced from text)

1. **Figure 1** (§6.1) — CPU–I/O burst cycle: process timeline (CPU/I/O bursts) and skewed burst-length distribution (after Figures 6.1–6.2).
2. **Figure 2** (§6.1) — scheduling path: ready queue → CPU scheduler → dispatcher → CPU → event; dispatch-latency callout and return path.
3. **Figure 3** (§6.3.1) — FCFS Gantt chart on the five-process set (P1 7, P2 4, P3 1, P4 4, P5 3).
4. **Figure 4** (§6.3.2) — SJF Gantt chart on the five-process set (P1 7, P3 1, P5 3, P2 4, P4 4).
5. **Figure 5** (§6.3.2 SRTF) — SRTF Gantt chart on the five-process set (P1 1, P2 1, P3 1, P2 3, P5 3, P4 4, P1 6).
6. **Figure 6** (§6.3.3) — nonpreemptive priority Gantt chart (P1 7, P2 4, P4 4, P3 1, P5 3).
7. **Figure 7** (§6.3.3) — starvation and aging: two-row Gantt, no aging (w = 20) vs aging +1 priority every 4 time units (w = 16).
8. **Figure 8** (§6.3.4) — RR q = 2 Gantt chart, 11 slices; P1 preempted at 2, 7, 15.
9. **Figure 9** (§6.3.4) — RR mechanics: circular ready-queue snapshots at t = 0, 2, 4 plus three-panel quantum trade-off.
10. **Figure 10** (§6.3.5) — multilevel queue scheduling: fixed priority between queues vs 80/20 time slicing.
11. **Figure 11** (§6.3.6) — three-queue multilevel feedback queue (Q0 RR 8 → Q1 RR 16 → Q2 FCFS; demotion and aging promotion).
12. **Figure 12** (§6.5) — asymmetric vs symmetric multiprocessing.
13. **Figure 13** (§6.5) — processor affinity and load balancing: per-CPU queues, pinned P1, push/pull migration, tension callout.
14. **Figure 14** (§6.5.4) — multicore and multithreading: dual-core, dual-threaded chip (4 logical processors) and the C/M thread timeline on one core (after Figures 6.10–6.11).
15. **Figure 15** (§6.8) — four algorithm-evaluation methods as an analytic → software → real-system spectrum with inputs/outputs and cost/accuracy arrow.
16. **Figure 16** (§6.8.1) — deterministic modeling comparison on the textbook workload: FCFS (avg 28 ms), SJF (13 ms), RR q = 10 (23 ms).

## Captioned tables (14)

1. **Table 1** (§6.1) — preemption points on the four transitions, nonpreemptive vs preemptive.
2. **Table 2** (§6.2) — five scheduling criteria: what each measures, formula and direction.
3. **Table 4** (§6.3) — the five-process set (arrival, burst, priority).
4. **Table 5** (§6.3.1) — FCFS schedule and averages (turnaround 11.00, waiting 7.20, response 7.20).
5. **Table 7** (§6.3.2) — exponential averaging with α = 0.5 and τ1 = 10.
6. **Table 8** (§6.3.2) — nonpreemptive SJF schedule and averages (10.00, 6.20, 6.20).
7. **Table 9** (§6.3.2 SRTF) — SRTF schedule and averages (8.00, 4.20, 1.60).
8. **Table 10** (§6.3.3) — nonpreemptive priority schedule and averages (11.60, 7.80, 7.80).
9. **Table 11** (§6.3.4) — RR q = 2 schedule with "First run" column and averages (12.40, 8.60, 2.40).
10. **Table 12** (§6.3.4) — RR quantum sweep q = 1, 2, 3, 4, ≥ 7 on the five-process set.
11. **Table 14** (§6.3) — all five algorithms side by side (preempt?, averages, starvation?, key property).
12. **Table 15** (§6.5.4) — coarse-grained vs fine-grained multithreading.
13. **Table 16** (§6.8) — advantages and disadvantages of the four evaluation methods.
14. **Table 17** (Exam focus) — exam question map (8 rows, paraphrased).

Unnumbered inline tables (3 `#dtable` calls with `caption: none`, internally numbered 3, 6, 13): reading the three time measures (§6.2 worked example); convoy summary FCFS/SRTF/RR (§6.3.1 worked example); Lab 4 overhead comparison FCFS vs RR q = 3 (§6.3.4 worked example).

## Worked examples (9 `#example` boxes)

1. Reading the three time measures off a Gantt chart — §6.2.
2. Order matters in FCFS — §6.3.1.
3. Convoy effect: one long process versus four short ones — §6.3.1.
4. SRTF on the textbook four-process set — §6.3.2.
5. Aging a low-priority process — §6.3.3.
6. Aging a very low priority (textbook 127 → 31.75 hours) — §6.3.3.
7. Context-switch overhead can reverse the ranking (Lab 4) — §6.3.4.
8. The textbook's deterministic-modeling comparison — §6.8.1.
9. Using Little's formula — §6.8.2.

The five-process runs for FCFS, SJF, SRTF, priority, and RR q = 2 are presented as Gantt figure + per-process table + sum arithmetic in prose (not inside `#example` boxes), with the q = 3 and preemptive-priority variants stated in prose and the side-by-side results in Table 14. All five-process numbers were checked with an independent scheduling script and by hand; the priority convention (lower value = higher priority) and the RR tie rule (Lab 4) are stated wherever they affect a schedule.

## Exam-note boxes (1)

- §6.8.4: how to write the 10-mark "evaluation methods" essay (Final 2024 Q2.1 style) — four-part structure with mark weightings, four methods + Little's law + concrete details + trade-off conclusion.

## Other template components

- **Definitions (8):** CPU scheduler, dispatcher, dispatch latency (§6.1); preemptive vs nonpreemptive (§6.1); SJF (§6.3.2); exponential averaging for burst prediction (§6.3.2); SRTF (§6.3.2); asymmetric and symmetric multiprocessing (§6.5); processor affinity — soft, hard, NUMA (§6.5); Little's formula (§6.8.2).
- **Keypoints (7):** scheduler vs dispatcher overhead (§6.1); waiting vs turnaround vs response (§6.2); SJF optimality limits (§6.3.2); FCFS = RR with infinite quantum and RR special cases (§6.3.4); multilevel queue vs MFQ (§6.3.6); multicore vs hardware multithreading and logical processors (§6.5); one-line algorithm distinctions for T/F and MCQ (Exam focus).
- **Pitfalls (10):** context switch ≠ dispatch latency (§6.1); criteria confusions and average waiting = average turnaround − average burst (§6.2); FCFS fairness/convoy (§6.3.1); SRTF preemption at arrivals and waiting arithmetic (§6.3.2); priority-number conventions and starvation (§6.3.3); RR quantum size, last-slice completion and same-instant arrivals (§6.3.4); multilevel queue processes cannot move (§6.3.5); load balancing vs affinity (§6.5); hardware threads vs software threads and multicore speed-up limits (§6.5); seven common lost marks (Exam focus).
- **Source notes (7):** §6.1; §6.2; §6.3.1–6.3.4; §6.3.5–6.3.6; §6.5; §6.8; Exam focus.
- **No `code-block` or `opill` usage:** the chapter has no algorithm code listing, and the RR queue pills are drawn with a local `qpill` helper matching the colour system.

## Exam alignment

- **Final 2023 Q3.61–64** — four 1.5-mark parts on one four-process table: average waiting under FCFS, SRTF, RR (q = 2) and nonpreemptive priority (lower value = higher priority). Matched to the worked Gantt + per-process tables in §6.3.1, §6.3.2 (SRTF), §6.3.3 and §6.3.4, and the six-step checklist in Exam focus.
- **Final 2024 Q2.3** — 5-mark RR with q = 3 on four processes: average waiting and turnaround. Matched to §6.3.4 (RR mechanics, completion = end of last slice, TAT = completion − arrival; q = 3 secondary result 9.60 / 13.40 / 3.80 ms).
- **Midterm 2026 Q4** — 4-mark SRTF on four processes: average turnaround and waiting. Matched to §6.3.2 (SRTF definition, textbook four-process worked example, five-process SRTF Gantt/table, pitfall on comparing remaining times at every arrival).
- **Final 2024 Q2.1** — 10-mark essay: evaluation methods for choosing a CPU scheduling algorithm, with advantages and disadvantages of each. Matched to §6.8 (Figures 15–16, Table 16, Little's law and its worked example) and the §6.8.4 `#exam-note` essay plan.
- **Final 2023 Q2 #42–46; Final 2024 Q1 #1–8 (MCQ topics)** — objectives; convoy effect (FCFS); SJF advantage; RR for time-sharing; dispatch latency; aging; large quantum → FCFS; response time → RR; multiprocessor challenges; preemptive vs nonpreemptive. Matched to §6.1–6.3 keypoints/pitfalls/definitions, the Table 14 comparison, and §6.5 pitfalls.
- **Final 2023 T/F #19–22** — dispatch-latency definition; SJF minimizes average waiting; FCFS = RR with infinite quantum; multilevel queue starvation (false under fixed priority). Matched to §6.1, §6.3.2 keypoint, §6.3.4 keypoint, §6.3.5 and the Exam focus distinctions box.
- **Midterm 2026 Q1 #9–10** — multilevel queue lets processes move (false; MFQ does); throughput is time to execute one process (false; turnaround). Matched to §6.3.5 pitfall, §6.3.6, and §6.2 Table 2/pitfall.
- **Lab 4 — CPU Scheduling** — trace RR with quantum and context-switch overhead; compute waiting, turnaround and utilization; explain overhead's effect. Matched to §6.3.4 (tie rule and Lab 4 worked example with FCFS 6.80/11.80 vs RR q = 3 12.60/17.60, utilization 86.2% vs 73.5%).
- **Paraphrase / source policy:** every past-exam reference is paraphrased by topic and format; no exam question text is reproduced verbatim. Final 2025 is not cited anywhere in the guide or these notes.

## Verification

- Compiled with Typst 0.15.1, zero errors: `typst compile scripts/study-guide-generation/typst/os/os-ch6-cpu-scheduling.typ data/study-guides/os/pdfs/os-ch6-cpu-scheduling.pdf`. `pdfinfo` reports **21 A4 pages** (`595.276 × 841.89 pts`), 556,243 bytes, not encrypted; source is 1,059 lines (`wc -l`).
- Rendered all 21 pages with `pdftoppm -r 75 -png` and visually checked cover, contents, every diagram/table page, the worked-example pages, and Exam focus; pages 8–11 and 14–15, 19–21 were re-rendered and re-checked after the final caption/citation edits. No blank pages, no clipped diagrams, no split callout boxes.
- Heading order matches the brief: 6.1, 6.2, 6.3, 6.5, 6.8, Exam focus; 16 `#diagram` figures, 16 `#diagram` captions; 16 figures numbered 1–16 and 14 captioned tables numbered 1, 2, 4, 5, 7–12, 14–17 (numbers 3, 6, 13 are uncaptioned inline worked-example tables).
- Only the three assigned files were created for this chapter: `scripts/study-guide-generation/typst/os/os-ch6-cpu-scheduling.typ`, `data/study-guides/os/pdfs/os-ch6-cpu-scheduling.pdf`, `data/extraction/os/guides/os-ch6-cpu-scheduling-coverage.md`. `lib/*.typ`, `subjects/os/**`, `data/study-guides/os/index.json` and `bank.json` were not modified; question assemblers/validators were not run; nothing was committed or pushed.

## Source gaps / caveats

- **Lecture deck ends before §6.5.4:** the provided Lecture 05 file stops at slide 36 (deck label 6.36, load balancing) and jumps to Algorithm Evaluation at slide 37. Multicore processors, hardware multithreading, coarse/fine-grained multithreading and the two-level scheduling examples (UltraSPARC T3, Itanium) are therefore covered from the 9e book only (§6.5.4, pp. 281–283, Figures 6.10–6.11); Figure 14 is an original redraw after those figures.
- **Deck label mapping:** in this deck, slide N carries deck label 6.N (cover/slide 1 is unlabelled; slide 10 is an image-only page with no extracted text). The source notes cite slide numbers and deck labels that match this mapping.
- **9th-edition subsection numbering:** in Silberschatz 9e, SRTF is not a separate numbered subsection — it is presented inside §6.3.2 (SJF); priority is §6.3.3, RR §6.3.4, multilevel queue §6.3.5 and MFQ §6.3.6. The guide follows this: the SRTF `===` heading is deliberately unnumbered, and the priority/RR/queue headings use 6.3.3–6.3.6. Earlier drafts' 6.3.3–6.3.7 numbering was corrected.
- **Book figures:** 9e has no numbered figure for the scheduler/dispatcher path (its Figure 6.3 is the burst-prediction graph), so Figure 2 is an original composition without a "book figure" reference; Figures 1, 14 are redrawn after Figures 6.1–6.2 and 6.10–6.11.
- **Out-of-syllabus sections:** §6.4, §6.6 and §6.7 are not covered (only a one-line pointer after §6.3 as required); the 9e book's §6.8.3–6.8.4 are covered from the book because Lecture 05 slides 42–44 include them.
- **Own worked set:** the five-process set (P1–P5) and the convoy/aging/Lab 4 examples are the guide's own worked examples (the Lab 4 example follows the lab's trace); the textbook's own examples (SJF bursts 6, 8, 7, 3; SRTF set (0,8), (1,4), (2,9), (3,5); deterministic bursts 10, 29, 3, 7, 12; aging priority 127) are also included and labelled as textbook examples. RR results depend on the stated same-instant arrival convention (Lab 4); the guide states it explicitly.
- **Queueing models:** §6.8.2 is limited to the book's treatment (distributions, server network, Little's law and its limits); no formula derivations or additional queueing-theory material are included.
- **Page count:** 21 A4 pages, within the 12–22 target; no shared-template changes were made.
