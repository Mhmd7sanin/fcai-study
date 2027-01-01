#import "../lib/os.typ": *

#show: os-guide-doc.with(
  chapter-label: "Chapter 6",
  title: "CPU Scheduling",
  range: "Sections 6.1–6.3, 6.5, 6.8",
  description: "How the operating system keeps the CPU busy: the CPU–I/O burst cycle, the scheduler and dispatcher path, FCFS, SJF/SRTF, priority and round-robin worked on one process set, multilevel queues, multiprocessor scheduling, and how to evaluate scheduling algorithms.",
  lectures: "Lecture 05",
  exam-matters: "Chapter 6 appears on every paper as a numeric scheduling problem — average waiting or turnaround for FCFS, SJF/SRTF, priority and round-robin (Final 2023 Q3.61–64; Final 2024 Q2.3; Midterm 2026 Q4) — plus T/F and MCQ items on definitions. Final 2025 maps Q1 #4, #7, #10, #12–13; Q2 #26–29; and six scheduling variants in Q5. Final 2024 Q2.1 is a 10-mark essay on the four algorithm-evaluation methods and their pros and cons. Practise drawing the Gantt chart and reading turnaround, waiting and response time off it.",
)

// ---- local helpers ----------------------------------------------------------
#let dtable(caption: none, columns: auto, header: (), rows: ()) = figure(
  kind: "table",
  supplement: [Table],
  caption: caption,
  data-table(columns: columns, header: header, rows: rows),
)

#let sm(txt) = text(font: "DejaVu Sans", size: 6.9pt, fill: o-muted)[#txt]
#let xnote(txt) = text(font: "DejaVu Sans", size: 7pt, fill: o-muted)[#txt]

// one fill per process, reused in every Gantt chart
#let c-p1 = o-blue-soft
#let c-p2 = o-warm
#let c-p3 = o-green-soft
#let c-p4 = rgb("#efeaf7")
#let c-p5 = rgb("#f3efe0")

#let cellblk(txt, fill: white, sc: o-muted, tc: o-ink, dashed: false, size: 6.8pt, h: none) = block(
  width: 100%,
  height: h,
  inset: (x: 3pt, y: 3pt),
  radius: 1.5pt,
  fill: fill,
  stroke: if dashed { (paint: sc, thickness: 0.6pt, dash: "dashed") } else { 0.6pt + sc },
)[#align(center + horizon)[#text(font: "DejaVu Sans", size: size, fill: tc)[#txt]]]

// =============================================================================
== 6.1 Basic Concepts

CPU scheduling is the basis of a *multiprogrammed* operating system. A single processor can execute only one process at a time, so whenever the CPU becomes idle the kernel must choose which of the ready processes runs next. Making that choice well is what keeps the CPU busy and makes the computer *more productive*.

=== The CPU–I/O burst cycle

A process alternates between two kinds of activity. It *executes on the CPU*, then it *waits for I/O* (or for an event), then it runs on the CPU again, and so on until it terminates. Each stretch of CPU execution is a *CPU burst*; each wait is an *I/O burst*. A process begins in a CPU burst and ends with one (usually followed by a short final I/O burst). The durations vary widely: some bursts last a few milliseconds, others much longer. Usually a large number of short CPU bursts and a small number of long CPU bursts are observed.

#diagram(caption: [The CPU–I/O burst cycle (after Figures 6.1 and 6.2). Left: one process alternates CPU bursts (blue) and I/O bursts (warm) many times before it terminates. Right: the distribution of CPU burst lengths — most bursts are short, very few are long.])[
  #grid(
    columns: (1.05fr, 0.95fr),
    column-gutter: 14pt,
    [
      #text(font: "DejaVu Sans", size: 7.4pt, weight: "bold", fill: o-blue)[ONE PROCESS OVER TIME] \
      #v(5pt)
      #grid(
        columns: (1fr, auto, 1.25fr, auto, 1fr, auto, 1.1fr, auto, 0.7fr),
        column-gutter: 2pt,
        align: horizon,
        block(width: 100%, height: 32pt, fill: o-blue-soft, stroke: 0.7pt + o-blue, radius: 2pt)[#align(center + horizon)[#text(size: 7.4pt, weight: "bold")[CPU burst]]],
        [#text(size: 8pt, fill: o-muted)[→]],
        block(width: 100%, height: 32pt, fill: o-warm, stroke: 0.7pt + o-rust, radius: 2pt)[#align(center + horizon)[#text(size: 7.4pt, weight: "bold")[I/O burst]]],
        [#text(size: 8pt, fill: o-muted)[→]],
        block(width: 100%, height: 32pt, fill: o-blue-soft, stroke: 0.7pt + o-blue, radius: 2pt)[#align(center + horizon)[#text(size: 7.4pt, weight: "bold")[CPU burst]]],
        [#text(size: 8pt, fill: o-muted)[→]],
        block(width: 100%, height: 32pt, fill: o-warm, stroke: 0.7pt + o-rust, radius: 2pt)[#align(center + horizon)[#text(size: 7.4pt, weight: "bold")[I/O burst]]],
        [#text(size: 8pt, fill: o-muted)[→]],
        block(width: 100%, height: 32pt, fill: o-blue-soft, stroke: 0.7pt + o-blue, radius: 2pt)[#align(center + horizon)[#text(size: 7.4pt, weight: "bold")[CPU]]],
      )
      #v(6pt)
      #text(size: 8.2pt)[*I/O-bound process* — spends more time doing I/O than computing: *many short* CPU bursts.]
      #v(2pt)
      #text(size: 8.2pt)[*CPU-bound process* — spends more time computing: *few long* CPU bursts.]
      #v(2pt)
      #text(size: 8pt, fill: o-muted)[A process leaves the CPU only when its burst ends: by requesting I/O (enters a waiting state) or by terminating.]
    ],
    [
      #text(font: "DejaVu Sans", size: 7.4pt, weight: "bold", fill: o-blue)[CPU BURST LENGTHS ARE SKEWED] \
      #v(5pt)
      #grid(
        columns: (46pt, 1fr),
        column-gutter: 5pt,
        row-gutter: 3pt,
        align: (right + horizon, left + horizon),
        [#text(font: "DejaVu Sans", size: 6.6pt, fill: o-muted)[short]], block(width: 14%, height: 12pt, fill: o-green-soft, stroke: 0.5pt + o-green, radius: 1pt)[],
        [#text(font: "DejaVu Sans", size: 6.6pt, fill: o-muted)[short]], block(width: 22%, height: 12pt, fill: o-green-soft, stroke: 0.5pt + o-green, radius: 1pt)[],
        [#text(font: "DejaVu Sans", size: 6.6pt, fill: o-muted)[medium]], block(width: 38%, height: 12pt, fill: o-blue-soft, stroke: 0.5pt + o-blue, radius: 1pt)[],
        [#text(font: "DejaVu Sans", size: 6.6pt, fill: o-muted)[long]], block(width: 66%, height: 12pt, fill: o-warm, stroke: 0.5pt + o-rust, radius: 1pt)[],
        [#text(font: "DejaVu Sans", size: 6.6pt, fill: o-muted)[very long]], block(width: 92%, height: 12pt, fill: o-warm, stroke: 0.5pt + o-rust, radius: 1pt)[],
      )
      #v(3pt)
      #text(font: "DejaVu Sans", size: 6.6pt, fill: o-muted)[frequency →]
      #v(3pt)
      #text(size: 8pt)[The shape of this distribution is why *shortest-job* policies work so well: if the CPU is given to the shortest burst first, the many short jobs do not sit behind one long burst.]
    ],
  )
]

=== The CPU scheduler and the dispatcher

The kernel component that makes the choice is the *CPU scheduler* (also called the short-term scheduler in Chapter 3). It keeps the ready processes in a *ready queue* and selects one of them whenever the CPU is free. The selected process is then handed the CPU by the *dispatcher*.

The scheduler is invoked whenever a process has to give up the CPU: on a *running → waiting* switch (e.g. an I/O request), a *running → ready* switch (an interrupt or expired time slice, which can cause preemption), a *waiting → ready* switch (I/O completion, after which the scheduler may preempt the running process in favour of the newly ready one), or *termination* (select another process, or idle if none is ready).

#definition(title: "CPU scheduler, dispatcher, dispatch latency")[
  *CPU scheduler* — the kernel routine that selects a process from the ready queue and allocates the CPU to it. *Dispatcher* — the module that gives control of the CPU to the process selected by the short-term scheduler. The dispatcher performs three jobs: (1) *switching context* from the old process to the new one, (2) *switching to user mode*, and (3) *jumping to the proper location in the user program* to restart that program. *Dispatch latency* — the time it takes for the dispatcher to stop one process and start another running.
]

#diagram(caption: [The scheduling path: the CPU scheduler selects a process from the ready queue, the dispatcher hands the CPU over, the process runs until some event gives the CPU back, and the cycle repeats. Dispatch latency is the overhead inside the dispatcher.])[
  #grid(
    columns: (1.05fr, auto, 1fr, auto, 1fr, auto, 1fr, auto, 1.05fr),
    column-gutter: 5pt,
    align: horizon,
    obox("Ready queue", [PCBs of processes\nwilling to run], fill: o-blue-soft, sc: o-blue),
    harr(),
    obox("CPU scheduler", [selects a process\n(replaces the running one)\nif a better candidate exists], fill: o-green-soft, sc: o-green),
    harr(),
    obox("Dispatcher", [gives the CPU to\nthe selected process], fill: o-warm, sc: o-rust),
    harr(),
    obox("CPU", [selected process\nis running], fill: o-blue-soft, sc: o-blue),
    harr(),
    obox("Event", [I/O request · wait\nquantum expires · interrupt\nfork / exit], fill: white, sc: o-muted),
  )
  #v(5pt)
  #block(width: 100%, fill: o-warm, stroke: 0.6pt + o-rust, radius: 2pt, inset: (x: 8pt, y: 5pt))[
    #align(center)[#text(size: 8.2pt)[*Dispatch latency* = the time for the dispatcher to stop one process and start another: *context switch* (save the old PCB, load the new PCB) + *switch to user mode* + *jump to the new program's proper location*. A context switch alone costs on the order of microseconds; the dispatcher is pure overhead because no user process runs during it.]]
  ]
  #v(5pt)
  #block(width: 100%, fill: o-blue-soft, stroke: 0.5pt + o-blue, radius: 2pt, inset: (x: 8pt, y: 4pt))[
    #align(center)[#text(size: 8pt)[*Return path:* an I/O completion, a finished wait or a new event moves the process from a device/event queue back to the *ready queue*; when the running process blocks, finishes or is preempted, the scheduler chooses again.]]
  ]
]

=== Preemptive versus nonpreemptive scheduling

A scheduling decision happens on all four transitions above, but only some systems allow the CPU to be taken away from a process that does not cooperate.

#dtable(
  caption: [Preemption points under preemptive and nonpreemptive CPU scheduling.],
  columns: (1.25fr, 1.15fr, 1.5fr),
  header: ("Transition", "Nonpreemptive", "Preemptive"),
  rows: (
    ([Running → Waiting], [Yes — the process blocks itself], [Yes]),
    ([Running → Ready], [No — the process keeps the CPU], [Yes — an interrupt or quantum expiry preempts it]),
    ([Waiting → Ready], [No — the running process continues], [Yes — the scheduler may preempt the running process]),
    ([Running → Terminated], [Yes], [Yes]),
  ),
)

#definition(title: "Preemptive vs nonpreemptive scheduling")[
  *Nonpreemptive* (cooperative) scheduling lets a process keep the CPU until it releases it voluntarily — by terminating or by switching to the waiting state. *Preemptive* scheduling allows the OS to take the CPU away from a process that is still ready to run, for example when its time quantum expires or when a higher-priority process arrives. Preemption requires care when two processes share data (Chapter 5). Almost all modern OSs (Windows, Linux, macOS) use preemptive scheduling for user processes.
]

#keypoint[
  Two separate costs sit under every schedule: the *scheduler's decision* and the *dispatcher's overhead*. A fast algorithm is pointless if its dispatcher overhead is large, and a short quantum spends a larger fraction of time in the dispatcher rather than executing user code.
]

#pitfall[
  A *context switch* is not the same as *dispatch latency*: the context switch is the save/restore of process state, while dispatch latency is the total time to stop one process and start another (context switch + switch to user mode + jump to the program's proper location). A nonpreemptive system can still context-switch; it simply never does so *involuntarily* while the running process is ready to continue.
]

#source-note[Sources: Silberschatz 9e §6.1 pp. 261–265 (Figures 6.1–6.2) · Lecture 05 slides 4–7 (deck labels 6.4–6.7: CPU–I/O burst cycle, histogram, CPU scheduler, dispatcher).]

// =============================================================================
== 6.2 Scheduling Criteria

Different algorithms have different properties, so we need a common set of measures to compare them. Each criterion is a number computed over the processes in the workload; unless stated otherwise, the textbook compares algorithms by their *average* value over all processes.

#dtable(
  caption: [The five scheduling criteria and their formulas. Arrival is the time the process entered the ready queue; completion (finish) is the time it finished its CPU burst; first run is the time it was first given the CPU.],
  columns: (1.05fr, 1.8fr, 1.75fr),
  header: ("Criterion", "What it measures", "Formula and direction"),
  rows: (
    ([*CPU utilization*], [Fraction of time the CPU is busy doing useful work. In a light load it may be only 40%; in a heavily loaded system 90% or more.], [Keep the CPU as *busy* as possible — *maximize*. No per-process formula.]),
    ([*Throughput*], [Number of processes completed per unit of time. Depends on the workload and on the scheduler.], [*Maximize*: throughput = (number of processes completed) / (total time).]),
    ([*Turnaround time*], [How long it takes to execute one particular process, from submission (arrival) to completion. It includes waiting in the ready queue, running on the CPU and any I/O time.], [$T_"turnaround" = "completion" - "arrival" = "waiting" + "burst"$; *minimize* the average.]),
    ([*Waiting time*], [Total time a process spends waiting in the ready queue — not the time it spends running or doing I/O.], [$T_"waiting" = T_"turnaround" - "burst" = "start" - "arrival"$ (if it runs once); *minimize* the average.]),
    ([*Response time*], [Time from submission of a request until the *first* response is produced — not until the process finishes. Important for interactive systems.], [$T_"response" = "first run" - "arrival"$; *minimize* the average.]),
  ),
)

#keypoint[
  *Waiting vs turnaround vs response.* Turnaround is the whole lifetime of the job; waiting is only its time in the ready queue; response is only the wait until it first gets the CPU. For a process that runs in one continuous burst with no I/O, waiting = response = start − arrival and turnaround = waiting + burst. In a preemptive schedule a process may start early and still accumulate waiting time later, so *response can be small while waiting is large*.
]

#example(title: "Reading the three time measures off a Gantt chart")[
  Suppose A arrives at 0 with burst 5 and B arrives at 1 with burst 2, and FCFS runs A then B.

  #align(center)[#gantt((("A", 5, c-p1), ("B", 2, c-p2)))]

  #dtable(
    columns: (0.7fr, 0.7fr, 0.7fr, 0.7fr, 1fr, 1fr, 1fr),
    header: ("Proc", "Arrival", "Burst", "Start", "Completion", "Waiting", "Turnaround"),
    rows: (
      ([A], [0], [5], [0], [5], [0], [5]),
      ([B], [1], [2], [5], [7], [4], [6]),
    ),
  )
  A has waiting 0, response 0 and turnaround 5. B has waiting $5 - 1 = 4$, response $5 - 1 = 4$ and turnaround $7 - 1 = 6 = "waiting" + "burst"$. Average waiting = $(0 + 4) slash 2 = 2$; average turnaround = $(5 + 6) slash 2 = 5.5$.
]

#pitfall[
  The criteria are easily confused in T/F and MCQ items. *Throughput* counts completed processes per unit time; it is *not* the time to execute one particular process (that is turnaround). *Response time* stops at the first run; *turnaround* ends at completion. *Waiting time* never includes the burst itself. Since averages are linear, *average waiting = average turnaround − average burst* when no I/O occurs in between (e.g. average turnaround 14 and bursts 7, 5, 3, 3 give average burst 4.5 and average waiting 9.5). A policy that improves one criterion can hurt another: shorter quantum improves response time but increases overhead and lowers throughput; favouring short jobs improves average waiting but can starve long ones.
]

#source-note[Sources: Silberschatz 9e §6.2 pp. 265–266 · Lecture 05 slides 8–9 (deck labels 6.8–6.9).]

#exam-note[
  *Final 2025 Q2 \#26–29 (p. 2).* Q2 \#26 conflates scheduler selection with the dispatcher's handoff, while its options omit the short-term scheduler; Q2 \#27's “all of the above” conflicts with its note that a running → waiting transition is voluntary. Keep the textbook distinctions clear. The remaining items test aging for priority starvation and exponential averaging for SJF burst prediction. Sources: *OS Final 2025.pdf*, p. 2 · Silberschatz 9e §§6.1–6.3, pp. 261–273 · Lecture 05 slides 4–28.
]

// =============================================================================
== 6.3 Scheduling Algorithms

The ready queue can be implemented as a FIFO queue, a priority queue, a tree or an unordered linked list; the scheduler picks a process from it and dispatches it. The algorithms below differ in how they pick, and whether they can preempt. To compare them honestly, every worked example uses the *same five processes*:

#dtable(
  caption: [The five-process set used for all worked examples in §6.3 (times in ms). Lower priority number = higher priority, the textbook convention.],
  columns: (0.8fr, 0.8fr, 0.8fr, 0.9fr),
  header: ("Process", "Arrival", "Burst", "Priority"),
  rows: (
    ([P1], [0], [7], [3]),
    ([P2], [1], [4], [1]),
    ([P3], [2], [1], [4]),
    ([P4], [3], [4], [2]),
    ([P5], [4], [3], [5]),
  ),
)

Because P1 has burst 7 and the last arrival is at 4, the CPU never idles: every algorithm runs from 0 to 19 ms and the comparison is clean. *Tie rule used throughout:* if two processes have the same relevant burst or priority, the one that arrived earlier goes first (FCFS on ties).

=== 6.3.1 First-Come, First-Served (FCFS)

The simplest algorithm: the ready queue is a FIFO queue. The process that has been waiting longest is taken first. FCFS is *nonpreemptive*: once the CPU is given to a process, it keeps it until it terminates or blocks.

#diagram(caption: [FCFS Gantt chart for the five-process set. P1 runs to completion (0–7), then P2, P3, P4 and P5 in arrival order.])[
  #gantt((("P1", 7, c-p1), ("P2", 4, c-p2), ("P3", 1, c-p3), ("P4", 4, c-p4), ("P5", 3, c-p5)))
]

#dtable(
  caption: [FCFS schedule for the five-process set. Averages are over all five processes.],
  columns: (0.65fr, 0.75fr, 0.65fr, 0.7fr, 0.9fr, 0.95fr, 0.75fr, 0.8fr),
  header: ("Proc", "Arrival", "Burst", "Start", "Completion", "Turnaround", "Waiting", "Response"),
  rows: (
    ([P1], [0], [7], [0], [7], [7], [0], [0]),
    ([P2], [1], [4], [7], [11], [10], [6], [6]),
    ([P3], [2], [1], [11], [12], [10], [9], [9]),
    ([P4], [3], [4], [12], [16], [13], [9], [9]),
    ([P5], [4], [3], [16], [19], [15], [12], [12]),
    ([*Average*], [—], [—], [—], [—], [*11.00*], [*7.20*], [*7.20*]),
  ),
)

Average waiting = $(0 + 6 + 9 + 9 + 12) slash 5 = 36 slash 5 = 7.20$ ms; average turnaround = $(7 + 10 + 10 + 13 + 15) slash 5 = 55 slash 5 = 11.00$ ms. With no I/O and no preemption, response time equals start − arrival, which here equals waiting time.

#example(title: "Order matters in FCFS")[
  Take three processes that all arrive at time 0 with bursts 24, 3 and 3 ms. If the long process goes first (P1, P2, P3), waiting times are 0, 24 and 27 → average 17 ms. If the two short processes go first (P2, P3, P1), waiting times are 0, 3 and 6 → average 3 ms. The Gantt chart is the same set of blocks in a different order, but the average waiting time falls from 17 to 3.
]

=== The convoy effect

FCFS suffers when one CPU-bound process holds the CPU for a long time while many short I/O-bound processes wait behind it. The short processes leave the ready queue only briefly because they finish their bursts quickly and then join the back of the I/O queue, while the long process hogs the CPU. This is the *convoy effect*: as the long process moves through the system, the short processes wait with it like cars behind a slow truck.

#example(title: "Convoy effect: one long process versus four short ones")[
  Long process L arrives at 0 with burst 24. Four short processes A, B, C, D arrive at 1, 2, 3, 4 with bursts 2, 2, 2, 2.

  *FCFS* — L runs first for 24 ms, then the short jobs run back-to-back:

  #align(center)[#gantt((("L", 24, c-p1), ("A", 2, c-p2), ("B", 2, c-p3), ("C", 2, c-p4), ("D", 2, c-p5)))]

  Waiting times: L = 0, A = 23, B = 24, C = 25, D = 26 → average *19.60* ms. Average turnaround = 26.00 ms, average response = 19.60 ms.

  *Shortest-remaining-time-first* (preemptive) fixes the convoy: L runs 1 ms, each short job runs its 2 ms, then L finishes its remaining 23 ms:

  #align(center)[#gantt((("L", 1, c-p1), ("A", 2, c-p2), ("B", 2, c-p3), ("C", 2, c-p4), ("D", 2, c-p5), ("L", 23, c-p1)))]

  Waiting times: L = 8, A = 0, B = 1, C = 2, D = 3 → average *2.80* ms. Average turnaround = 9.20 ms, average response = 1.20 ms.

  #dtable(
    columns: (1.1fr, 0.9fr, 0.95fr, 0.95fr),
    header: ("Algorithm", "Avg waiting", "Avg turnaround", "Avg response"),
    rows: (
      ([FCFS], [19.60], [26.00], [19.60]),
      ([SRTF], [2.80], [9.20], [1.20]),
      ([RR, quantum 2], [4.40], [10.80], [2.80]),
    ),
  )
  The same five bursts, scheduled differently, change average waiting by a factor of seven. RR with quantum 2 gives L 2 ms, then each short job 2 ms, then L 2 ms again, then the remaining short jobs, and finally L's last 20 ms.
]

#pitfall[
  FCFS is *not* "fair" in the everyday sense: a short job can wait behind a long one with no limit. It is also nonpreemptive, so an interactive process behind a CPU-bound job becomes sluggish. FCFS has no starvation in the formal sense (every process eventually runs), but its average waiting time is often poor. Higher variance in waiting time is another FCFS weakness.
]

=== 6.3.2 Shortest-Job-First (SJF)

The *Shortest-Job-First* (also *shortest-next-CPU-burst*) algorithm associates with each process the length of its *next* CPU burst. When the CPU is free, it is given to the process with the smallest next CPU burst. If two processes have the same burst length, FCFS breaks the tie. The basic SJF algorithm described here is *nonpreemptive*.

#definition(title: "Shortest-Job-First (SJF)")[
  Nonpreemptive scheduling that selects, among the processes in the ready queue, the one with the *shortest predicted next CPU burst*. "Shortest" refers to the *next* burst, not the total remaining execution time of the process.
]

=== Why SJF is optimal (and why it is hard to use)

*Optimality.* For a set of processes that are all available at the same time, SJF gives the *minimum average waiting time* among all nonpreemptive algorithms. The exchange argument is short: if a short burst is scheduled immediately after a long burst while another short burst waits, swapping the two reduces the waiting time of every intervening process and leaves the long process no worse off by more than the short ones gain; repeating the swap puts the shortest bursts first. In this restricted setting, no other nonpreemptive order can beat SJF on average waiting.

*The catch.* The length of the *next* CPU burst cannot be known in advance — it can only be measured after the fact. In practice the scheduler *predicts* it using an *exponentially weighted moving average* of past bursts, so SJF is really "shortest-predicted-job-first".

#definition(title: "Exponential averaging for burst prediction")[
  Let $t_n$ be the length of the $n$-th CPU burst (measured) and $tau_n$ its prediction, made before the burst occurs. The next prediction is
  $ tau_(n+1) = alpha t_n + (1 - alpha) tau_n, quad 0 <= alpha <= 1, $
  where $alpha$ controls the relative weight of recent and past history. If $alpha = 0$, the recent measurement is ignored and $tau$ never changes; if $alpha = 1$, only the most recent burst matters. A common choice is $alpha = 0.5$, which gives recent and past history equal weight.
]

#dtable(
  caption: [Exponential averaging with $alpha = 0.5$ and $tau_1 = 10$. Each row updates the prediction for the following burst: $tau_(n+1) = 0.5 t_n + 0.5 tau_n$.],
  columns: (0.45fr, 1fr, 1.35fr, 1.45fr),
  header: ([Burst n], [Actual $t_n$], [Predicted $tau_n$], [Next prediction $tau_(n+1)$]),
  rows: (
    ([1], [6], [10], [8]),
    ([2], [4], [8], [6]),
    ([3], [6], [6], [6]),
    ([4], [4], [6], [5]),
    ([5], [13], [5], [9]),
    ([6], [13], [9], [11]),
    ([7], [13], [11], [12]),
  ),
)

#diagram(caption: [SJF (nonpreemptive) Gantt chart for the five-process set. At 0 only P1 is ready; at 7 the ready bursts are P2 = 4, P3 = 1, P4 = 4, P5 = 3, so P3 runs first, then P5, then the P2/P4 tie is broken by earlier arrival (P2), and P4 finishes last.])[
  #gantt((("P1", 7, c-p1), ("P3", 1, c-p3), ("P5", 3, c-p5), ("P2", 4, c-p2), ("P4", 4, c-p4)))
]

#dtable(
  caption: [Nonpreemptive SJF schedule for the five-process set. P3 and P5 jump ahead of the earlier-arriving P2 because their bursts are shorter.],
  columns: (0.65fr, 0.75fr, 0.65fr, 0.7fr, 0.9fr, 0.95fr, 0.75fr, 0.8fr),
  header: ("Proc", "Arrival", "Burst", "Start", "Completion", "Turnaround", "Waiting", "Response"),
  rows: (
    ([P1], [0], [7], [0], [7], [7], [0], [0]),
    ([P2], [1], [4], [11], [15], [14], [10], [10]),
    ([P3], [2], [1], [7], [8], [6], [5], [5]),
    ([P4], [3], [4], [15], [19], [16], [12], [12]),
    ([P5], [4], [3], [8], [11], [7], [4], [4]),
    ([*Average*], [—], [—], [—], [—], [*10.00*], [*6.20*], [*6.20*]),
  ),
)

Average waiting = $(0 + 10 + 5 + 12 + 4) slash 5 = 31 slash 5 = 6.20$ ms; average turnaround = $(7 + 14 + 6 + 16 + 7) slash 5 = 50 slash 5 = 10.00$ ms. Short jobs P3 and P5 overtake P2, cutting average waiting by 1.00 ms compared with FCFS. In the textbook's all-arrive-at-0 example with bursts 6, 8, 7, 3 ms, SJF orders them 3, 6, 7, 8 and achieves average waiting 7 ms versus 10.25 ms for FCFS.

#keypoint[
  SJF is optimal for *minimum average waiting time* only when all processes are available at the same time and scheduling is nonpreemptive. Once arrivals are staggered, the preemptive variant (SRTF, next) is usually better; and because burst lengths are predictions, the theoretical optimum is limited by prediction error. SJF can *starve* long bursts: while short jobs keep arriving, a long job may never be chosen.
]

=== Shortest-Remaining-Time-First (SRTF)

*Shortest-Remaining-Time-First* is the *preemptive* version of SJF, sometimes called preemptive SJF. When a new process arrives, its next CPU burst is compared with the *remaining* time of the process currently executing. If the new process needs less time, the current process is preempted; otherwise it continues. Ties leave the running process on the CPU (no preemption unless the new remaining time is *strictly* smaller).

#definition(title: "Shortest-Remaining-Time-First (SRTF)")[
  Preemptive scheduling that always runs the process whose *remaining* CPU burst is shortest. It is SJF with preemption at arrival times. When all processes arrive together, or preemption is disabled, SRTF reduces to ordinary (nonpreemptive) SJF.
]

#example(title: "SRTF on the textbook four-process set")[
  P1 arrives at 0 with burst 8; P2 at 1 with 4; P3 at 2 with 9; P4 at 3 with 5. Under SRTF: P1 runs 0–1; P2 (4 < remaining 7) runs 1–5; P4 (5 < remaining 9 of P3 and 7 of P1) runs 5–10; P1 runs 10–17; P3 runs 17–26. Waiting = completion − arrival − burst: P1 $17 - 0 - 8 = 9$, P2 $5 - 1 - 4 = 0$, P3 $26 - 2 - 9 = 15$, P4 $10 - 3 - 5 = 2$. Average waiting = $(9 + 0 + 15 + 2) slash 4 = 26 slash 4 = 6.5$ ms, better than nonpreemptive SJF on the same set (7.75 ms). The Gantt blocks are P1: 0–1, P2: 1–5, P4: 5–10, P1: 10–17, P3: 17–26.
]

#diagram(caption: [SRTF Gantt chart for the five-process set. Each arrival triggers a comparison with the running process's remaining time: P2 preempts P1 at 1, P3 preempts P2 at 2, P2 resumes at 3 and finishes at 6, then P5, P4 and the tail of P1 run in shortest-remaining order.])[
  #gantt((("P1", 1, c-p1), ("P2", 1, c-p2), ("P3", 1, c-p3), ("P2", 3, c-p2), ("P5", 3, c-p5), ("P4", 4, c-p4), ("P1", 6, c-p1)))
]

#dtable(
  caption: [SRTF schedule for the five-process set. P1 is preempted at t = 1 and waits while P2, P3, P5 and P4 run; it still completes at 19.],
  columns: (0.65fr, 0.75fr, 0.65fr, 0.7fr, 0.9fr, 0.95fr, 0.75fr, 0.8fr),
  header: ("Proc", "Arrival", "Burst", "Start", "Completion", "Turnaround", "Waiting", "Response"),
  rows: (
    ([P1], [0], [7], [0], [19], [19], [12], [0]),
    ([P2], [1], [4], [1], [6], [5], [1], [0]),
    ([P3], [2], [1], [2], [3], [1], [0], [0]),
    ([P4], [3], [4], [9], [13], [10], [6], [6]),
    ([P5], [4], [3], [6], [9], [5], [2], [2]),
    ([*Average*], [—], [—], [—], [—], [*8.00*], [*4.20*], [*1.60*]),
  ),
)

Average turnaround = $(19 + 5 + 1 + 10 + 5) slash 5 = 40 slash 5 = 8.00$ ms; average waiting = $(12 + 1 + 0 + 6 + 2) slash 5 = 21 slash 5 = 4.20$ ms; average response = $(0 + 0 + 0 + 6 + 2) slash 5 = 8 slash 5 = 1.60$ ms. SRTF beats nonpreemptive SJF on both waiting (4.20 vs 6.20) and turnaround (8.00 vs 10.00), and its response time is far better because every new short job gets the CPU almost immediately.

#pitfall[
  When drawing an SRTF Gantt chart, compare remaining times *at every arrival*, not just at completion times. A running process can be preempted and then stay off the CPU for a long time: P1 is preempted at t = 1 and does not resume until t = 13, and P2 is preempted at t = 2 and resumes at t = 3. Waiting time is still completion − arrival − burst; do *not* count its own execution intervals as waiting. SRTF also inherits SJF's starvation risk: a long process can be pushed back indefinitely by a steady stream of shorter arrivals.
]

#exam-note[
  *Final 2025 Q1 \#13 (p. 1).* “Preemptive SJF” is another name for SRTF. Sources: *OS Final 2025.pdf*, p. 1 · Silberschatz 9e §6.3.2, pp. 269–271 · Lecture 05 slides 13–17.
]

=== 6.3.3 Priority Scheduling

A *priority* is associated with every process, and the CPU is allocated to the process with the highest priority. In the textbook (and in this guide) *a smaller priority number means a higher priority*: priority 1 beats priority 4. Ties are broken by FCFS. Priority scheduling comes in two flavours:

- *Nonpreemptive* — the running process keeps the CPU until it terminates or blocks; a higher-priority process arriving during the burst simply waits in the ready queue.
- *Preemptive* — a newly arriving process with higher priority than the running one takes the CPU immediately.

Priorities can be defined *internally* (using measurable quantities such as time limits, memory requirements, number of open files, or the ratio of average I/O burst to average CPU burst) or *externally* (by criteria outside the OS, such as user importance or department). They can also be *static* (fixed) or *dynamic* (changed during execution, as in aging below).

#diagram(caption: [Nonpreemptive priority Gantt chart for the five-process set (lower number = higher priority). P1 runs 0–7; at 7 the highest-priority ready process is P2 (priority 1), then P4 (2), then P3 (4), then P5 (5).])[
  #gantt((("P1", 7, c-p1), ("P2", 4, c-p2), ("P4", 4, c-p4), ("P3", 1, c-p3), ("P5", 3, c-p5)))
]

#dtable(
  caption: [Nonpreemptive priority schedule (priorities 1 = highest, 5 = lowest). Waiting increases sharply for the low-priority short process P3, which waits behind longer jobs.],
  columns: (0.65fr, 0.75fr, 0.65fr, 0.75fr, 0.7fr, 0.9fr, 0.95fr, 0.75fr, 0.8fr),
  header: ("Proc", "Arrival", "Burst", "Priority", "Start", "Completion", "Turnaround", "Waiting", "Response"),
  rows: (
    ([P1], [0], [7], [3], [0], [7], [7], [0], [0]),
    ([P2], [1], [4], [1], [7], [11], [10], [6], [6]),
    ([P3], [2], [1], [4], [15], [16], [14], [13], [13]),
    ([P4], [3], [4], [2], [11], [15], [12], [8], [8]),
    ([P5], [4], [3], [5], [16], [19], [15], [12], [12]),
    ([*Average*], [—], [—], [—], [—], [—], [*11.60*], [*7.80*], [*7.80*]),
  ),
)

Average waiting = $(0 + 6 + 13 + 8 + 12) slash 5 = 39 slash 5 = 7.80$ ms; average turnaround = $(7 + 10 + 14 + 12 + 15) slash 5 = 58 slash 5 = 11.60$ ms. Notice that P3 needs only 1 ms of CPU but waits 13 ms because its priority is low. If the scheduler were *preemptive*, P2 would preempt P1 at t = 1; after P2 finishes at t = 5 the highest-priority ready process is P4 (priority 2), ahead of P1 (priority 3). The Gantt chart becomes P1:1, P2:4, P4:4, P1:6, P3:1, P5:3, with average waiting 7.00 ms, average turnaround 10.80 ms and average response 5.40 ms — lower than the nonpreemptive variant, at the cost of preempting P1 at t = 1 and delaying its completion from 7 to 15.

=== Starvation and aging

Priority scheduling can leave a low-priority process waiting indefinitely: if higher-priority processes keep arriving, the CPU is never given to the low-priority one. A process that is ready but has been passed over for an unbounded time is *starved* (indefinitely blocked). The classic remedy is *aging*: gradually increase the priority of processes that wait for a long time, so that no process waits for ever.

#example(title: "Aging a low-priority process")[
  Low-priority process $P_L$ arrives at t = 0 with burst 2 and priority 5 (lowest). High-priority processes $H_1, H_2, dots, H_10$ arrive at t = 0, 2, 4, …, 18, each with burst 2 and priority 1.

  *Without aging*, every $H_i$ beats $P_L$, so $P_L$ waits until the last high-priority job finishes: it runs 20–22, waiting *20 ms*. If the stream of high-priority jobs never stops, $P_L$ is never scheduled at all — *starvation*.

  #diagram(caption: [Starvation and aging. Top: without aging, the low-priority process is pushed past ten high-priority bursts. Bottom: with aging (+1 priority every 4 time units), its priority reaches 1 at t = 16, so it ties with H9 and wins the tie by earlier arrival.])[
    #grid(
      columns: (84pt, 1fr),
      column-gutter: 6pt,
      row-gutter: 5pt,
      align: (right + horizon, left + horizon),
      [#text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-rust)[no aging] #text(font: "DejaVu Sans", size: 6.4pt, fill: o-muted)[w = 20]],
      [#gantt((("H1", 2, c-p2), ("H2", 2, c-p2), ("H3", 2, c-p2), ("H4", 2, c-p2), ("H5", 2, c-p2), ("H6", 2, c-p2), ("H7", 2, c-p2), ("H8", 2, c-p2), ("H9", 2, c-p2), ("H10", 2, c-p2), ("PL", 2, c-p1)), axis: false)],
      [#text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-green)[aging] #text(font: "DejaVu Sans", size: 6.4pt, fill: o-muted)[w = 16]],
      [#gantt((("H1", 2, c-p2), ("H2", 2, c-p2), ("H3", 2, c-p2), ("H4", 2, c-p2), ("H5", 2, c-p2), ("H6", 2, c-p2), ("H7", 2, c-p2), ("H8", 2, c-p2), ("PL", 2, c-p1), ("H9", 2, c-p2), ("H10", 2, c-p2)), axis: false)],
    )
    #v(2pt)
    #xnote[Time runs left to right in 2-ms blocks: each row starts at t = 0 with H1 (0–2). Without aging the low-priority job PL runs only after all ten high-priority jobs; with aging it runs at t = 16–18 and the last high-priority job ends at t = 22.]
  ]

  *With aging*, the scheduler increases $P_L$'s priority (decreases its number) by 1 every 4 time units: priority 5 at t = 0, 4 at t = 4, 3 at t = 8, 2 at t = 12 and 1 at t = 16. At t = 16 the high-priority H9 also has priority 1, but $P_L$ arrived earlier, so $P_L$ wins the tie and runs 16–18 — waiting *16 ms* instead of 20 (or instead of forever).
]

#example(title: "Aging a very low priority")[
  In the textbook's example the lowest priority is 127 and higher priority is represented by a smaller number. If a process with priority 127 waits, its priority is increased by 1 (number decreased by 1) every 15 minutes. To reach priority 0 requires $127 times 15 = 1905$ minutes $= 31.75$ hours — the process is guaranteed to run within about 32 hours.
]

#pitfall[
  Two conventions exist for priority numbers: some systems give the highest priority to the *smallest* number (book and slides), others to the *largest*. Always read the question's table header ("lower value = higher priority" or the reverse). A preemptive priority scheduler needs a tie rule too (usually FCFS); and priority scheduling has high *starvation* risk, whereas aging removes it by making priority depend on waiting time.
]

=== 6.3.4 Round-Robin (RR)

*Round-Robin* scheduling is designed for time-sharing systems. It is FCFS with *preemption* enabled by a fixed *time quantum* (also called a *time slice*), typically 10–100 ms. The ready queue is kept as a circular FIFO queue:

1. The CPU scheduler takes the first process from the ready queue and dispatches it for at most one quantum.
2. If the process's CPU burst is shorter than the quantum, it releases the CPU voluntarily (it terminates or blocks for I/O) and the scheduler moves on.
3. If the burst is longer than the quantum, the timer interrupts after one quantum, a context switch occurs, and the preempted process is placed at the *tail* of the ready queue.
4. Newly arriving processes are also placed at the tail of the ready queue.

#keypoint[
  *Two special cases.* If the quantum is very large (at least the longest CPU burst), RR behaves exactly like FCFS — so *FCFS is RR with an infinite quantum*. If the quantum is very small, RR produces many context switches and dispatcher overhead dominates. In RR, every process gets the CPU within at most $(n - 1) q$ time units between its turns, so RR has no starvation.
]

*Tie convention used here (Lab 4 rule).* When a new process arrives at the same instant that a running process's quantum expires, the new arrival is placed in the ready queue *before* the preempted process. This matters in our example: P3 arrives at t = 2 just as P1's first quantum ends, so P3 is queued ahead of P1.

#diagram(caption: [Round-Robin with quantum q = 2 for the five-process set. P1 is preempted at 2, 7 and 15; the P1 → P2 → P3 → P1 → P4 → P5 → P2 → P1 → P4 → P5 → P1 sequence shows the circular rotation of the ready queue.])[
  #gantt((("P1", 2, c-p1), ("P2", 2, c-p2), ("P3", 1, c-p3), ("P1", 2, c-p1), ("P4", 2, c-p4), ("P5", 2, c-p5), ("P2", 2, c-p2), ("P1", 2, c-p1), ("P4", 2, c-p4), ("P5", 1, c-p5), ("P1", 1, c-p1)))
]

#dtable(
  caption: [Round-Robin schedule, q = 2. "First run" is the start of the process's first slice; completion, turnaround and waiting use the end of its last slice. P1 is split into four slices and waits 12 ms in total despite starting at time 0.],
  columns: (0.65fr, 0.75fr, 0.65fr, 0.75fr, 0.9fr, 0.95fr, 0.75fr, 0.8fr),
  header: ("Proc", "Arrival", "Burst", "First run", "Completion", "Turnaround", "Waiting", "Response"),
  rows: (
    ([P1], [0], [7], [0], [19], [19], [12], [0]),
    ([P2], [1], [4], [2], [13], [12], [8], [1]),
    ([P3], [2], [1], [4], [5], [3], [2], [2]),
    ([P4], [3], [4], [7], [17], [14], [10], [4]),
    ([P5], [4], [3], [9], [18], [14], [11], [5]),
    ([*Average*], [—], [—], [—], [—], [*12.40*], [*8.60*], [*2.40*]),
  ),
)

Average waiting = $(12 + 8 + 2 + 10 + 11) slash 5 = 43 slash 5 = 8.60$ ms; average turnaround = $(19 + 12 + 3 + 14 + 14) slash 5 = 62 slash 5 = 12.40$ ms; average response = $(0 + 1 + 2 + 4 + 5) slash 5 = 12 slash 5 = 2.40$ ms. Compare with FCFS on the same processes: RR's average waiting is *higher* (8.60 vs 7.20) and turnaround is higher (12.40 vs 11.00), but its average response is far *better* (2.40 vs 7.20) because every process starts quickly. For q = 3 the same set gives average waiting 9.60, average turnaround 13.40 and average response 3.80 (Gantt: P1:3, P2:3, P3:1, P4:3, P1:3, P5:3, P2:1, P4:1, P1:1).

#diagram(caption: [Round-Robin mechanics. Top: snapshots of the circular ready queue for q = 2 — each finished or expired slice moves to the tail, and at t = 2 the new arrival P3 enters ahead of the preempted P1. Bottom: the quantum trade-off — too small wastes the CPU on context switches, too large turns RR back into FCFS.])[
  #let qpill(lbl, fill: o-blue-soft, sc: o-blue) = box(
    inset: (x: 4pt, y: 1.5pt), radius: 2pt, stroke: 0.6pt + sc, fill: fill,
  )[#text(font: "DejaVu Sans", size: 6.7pt, weight: "bold", fill: sc)[#lbl]]
  #grid(
    columns: (1.15fr, 0.85fr, 2.25fr),
    column-gutter: 6pt,
    row-gutter: 5pt,
    align: (left + horizon, center + horizon, left + horizon),
    [#text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[t = 0 — dispatch P1]], [#qpill("CPU: P1", fill: o-blue-soft, sc: o-blue)], [#text(size: 7.6pt, fill: o-muted)[ready queue: (empty)]],
    [#text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[t = 2 — P1's quantum ends; P3 arrives]], [#text(size: 7.4pt)[next: P2]], [#qpill("head") #h(1.5pt) #qpill("P2", fill: c-p2, sc: o-rust) #qpill("P3", fill: c-p3, sc: o-green) #qpill("P1", fill: c-p1, sc: o-blue) #h(1.5pt) #qpill("tail") #h(3pt) #sm[new P3 queues before preempted P1]],
    [#text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[t = 4 — P2's quantum ends; P4, P5 arrived]], [#text(size: 7.4pt)[next: P3]], [#qpill("head") #h(1.5pt) #qpill("P3", fill: c-p3, sc: o-green) #qpill("P1", fill: c-p1, sc: o-blue) #qpill("P4", fill: c-p4, sc: o-green) #qpill("P5", fill: c-p5, sc: o-rust) #qpill("P2", fill: c-p2, sc: o-rust) #h(1.5pt) #qpill("tail") #h(3pt) #sm[P2 moves to the tail]],
  )
  #v(6pt)
  #grid(
    columns: (1fr, auto, 1fr, auto, 1fr),
    column-gutter: 4pt,
    align: horizon,
    block(width: 100%, fill: o-warm, stroke: 0.6pt + o-rust, radius: 2pt, inset: (x: 6pt, y: 5pt))[
      #align(center)[#text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-rust)[q too small] \ #text(size: 7.8pt)[many context switches; dispatcher overhead eats CPU time]]
    ],
    [#text(size: 10pt, fill: o-muted)[⇄]],
    block(width: 100%, fill: o-green-soft, stroke: 0.6pt + o-green, radius: 2pt, inset: (x: 6pt, y: 5pt))[
      #align(center)[#text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-green)[q well chosen] \ #text(size: 7.8pt)[large relative to context-switch time; good response at low overhead]]
    ],
    [#text(size: 10pt, fill: o-muted)[⇄]],
    block(width: 100%, fill: o-blue-soft, stroke: 0.6pt + o-blue, radius: 2pt, inset: (x: 6pt, y: 5pt))[
      #align(center)[#text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-blue)[q too large] \ #text(size: 7.8pt)[no effective preemption; RR degenerates into FCFS]]
    ],
  )
]

=== Effect of the quantum size

The table below fixes the five-process set and varies only the quantum. (For q ≥ 7 no process is ever preempted, so the schedule is exactly FCFS.)

#dtable(
  caption: [Round-Robin with different quantum sizes on the same five-process set. Average waiting and turnaround are not monotonic in q because arrivals interact with slice boundaries; average response time grows steadily with q.],
  columns: (0.8fr, 0.9fr, 1fr, 0.9fr, 1.9fr),
  header: ("Quantum q", "Avg waiting", "Avg turnaround", "Avg response", "What happens"),
  rows: (
    ([1], [8.00], [11.80], [1.20], [Every process gets 1-ms slices; best response, most context switches]),
    ([2], [8.60], [12.40], [2.40], [Worked example above; 11 slices]),
    ([3], [9.60], [13.40], [3.80], [9 slices; P2 and P4 finish in their second turns]),
    ([4], [7.20], [11.00], [4.80], [P1 is preempted once; average wait happens to equal FCFS]),
    ([7 or more], [7.20], [11.00], [7.20], [No preemption: identical to FCFS]),
  ),
)

A single 10-ms process needs *1 context switch* with q = 6, *0* with q = 12, and *9* with q = 1; three 10-ms processes arriving together average 29 ms turnaround with q = 1 versus 20 ms with q = 10.

#example(title: "Context-switch overhead can reverse the ranking (Lab 4)")[
  Five jobs arrive with bursts J1 (0, 4), J2 (1, 8), J3 (3, 2), J4 (10, 6), J5 (12, 5). Suppose each context switch costs 1 unit spent in the dispatcher. FCFS runs J1 0–4, CS, J2 5–13, CS, J3 14–16, CS, J4 17–23, CS, J5 24–29; RR (q = 3) with one CS per slice change finishes the last job at 34 (Lab 4 trace):

  #dtable(
    columns: (1.2fr, 1fr, 1.15fr, 1.15fr),
    header: ("Schedule (CS = 1)", "Avg waiting", "Avg turnaround", "CPU utilization"),
    rows: (
      ([FCFS], [6.80], [11.80], [$25 slash 29 = 86.2%$]),
      ([RR, q = 3], [12.60], [17.60], [$25 slash 34 = 73.5%$]),
    ),
  )
  The useful CPU time is the same 25 units in both rows, but RR performs 9 context switches against 4 for FCFS, adding 5 units of pure overhead. Without accounting for the switch, RR looks more attractive; with it, its average wait is nearly twice FCFS's and utilization drops by about 13 percentage points.
]

#pitfall[
  *Quantum too large* → RR behaves like FCFS (response time becomes as bad as FCFS). *Quantum too small* → context-switch overhead dominates and actual throughput falls. The quantum must be large relative to the context-switch time, but small enough to give good response. In the Gantt chart, remember that the *last* completion determines turnaround and waiting, not the first slice; and apply the same-instant arrival rule consistently (state your rule in the answer if the question does not specify one).
]

#exam-note[
  *Final 2025 Q1 \#7 and \#10 (p. 1).* RR is preemptive; with an extremely large quantum it approaches FCFS, not SJF. Sources: *OS Final 2025.pdf*, p. 1 · Silberschatz 9e §6.3.4, pp. 271–273 · Lecture 05 slides 23–28.
]

#source-note[Sources: Silberschatz 9e §6.3.1–6.3.4 pp. 266–273 (SRTF is the preemptive part of §6.3.2) · Lecture 05 slides 11–28 (deck labels 6.11–6.28: FCFS, SJF/SRTF, priority and RR examples) · Lab 4 — CPU Scheduling, Round-Robin rule and context-switch simulation.]

=== 6.3.5 Multilevel Queue Scheduling

When processes have very different scheduling needs, one ready queue is not enough. *Multilevel queue scheduling* partitions the ready queue into several *separate queues*, for example an interactive foreground queue and a batch background queue. Each process is *permanently assigned* to one queue (at creation, or by memory size, process type, priority or other criteria), and each queue has its own scheduling algorithm. The foreground queue might run *RR* (interactivity, quick response) while the background queue runs *FCFS* (long CPU-bound jobs).

There must also be scheduling *between* the queues, which is usually either:

- *Fixed priority between queues* — every process in the foreground queue gets absolute priority over every process in the background queue. A new foreground process preempts a running background process. Easy to implement, but a batch process can starve if the foreground is busy.
- *Time slicing between queues* — each queue receives a fixed fraction of the CPU time. For example, the foreground queue gets *80%* of the CPU (scheduled by RR) and the background queue gets *20%* (scheduled by FCFS). Each queue's own algorithm then operates inside its share.

#diagram(caption: [Multilevel queue scheduling with foreground RR and background FCFS. Left: with fixed priority between queues, background processes run only when the foreground queue is empty, so they can starve. Right: with time slicing, the CPU time is divided between the queues (e.g. 80% foreground, 20% background) and each queue schedules its own processes. Processes never move from one queue to the other.])[
  #grid(
    columns: (1.12fr, 0.95fr),
    column-gutter: 14pt,
    [
      #text(font: "DejaVu Sans", size: 7.3pt, weight: "bold", fill: o-blue)[FIXED PRIORITY BETWEEN QUEUES] \
      #v(4pt)
      #block(width: 100%, fill: o-blue-soft, stroke: 0.6pt + o-blue, radius: 2pt, inset: (x: 5pt, y: 5pt))[
        #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[Foreground queue — RR (highest priority)] \
        #v(2pt)
        #box(inset: (x: 4pt, y: 1.5pt), radius: 2pt, stroke: 0.6pt + o-blue, fill: white)[*P1*] #h(2pt)
        #box(inset: (x: 4pt, y: 1.5pt), radius: 2pt, stroke: 0.6pt + o-blue, fill: white)[*P2*] #h(2pt)
        #box(inset: (x: 4pt, y: 1.5pt), radius: 2pt, stroke: 0.6pt + o-blue, fill: white)[*P3*]
      ]
      #v(3pt)
      #block(width: 100%, fill: o-warm, stroke: (paint: o-rust, thickness: 0.6pt, dash: "dashed"), radius: 2pt, inset: (x: 5pt, y: 5pt))[
        #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-rust)[Background queue — FCFS (lower priority)] \
        #v(2pt)
        #box(inset: (x: 4pt, y: 1.5pt), radius: 2pt, stroke: 0.6pt + o-rust, fill: white)[*P4*] #h(2pt)
        #box(inset: (x: 4pt, y: 1.5pt), radius: 2pt, stroke: 0.6pt + o-rust, fill: white)[*P5*]
      ]
      #v(4pt)
      #grid(columns: (1fr, auto, auto), column-gutter: 5pt, align: horizon,
        [#text(size: 7.6pt)[Foreground preempts background; background runs only if foreground is empty]], [#text(fill: o-muted)[→]], [#obox("CPU", [one at\na time], fill: o-green-soft, sc: o-green)],
      )
      #v(3pt)
      #text(size: 7.4pt, fill: o-rust)[Risk: a batch process can *starve* while interactive processes keep arriving.]
    ],
    [
      #text(font: "DejaVu Sans", size: 7.3pt, weight: "bold", fill: o-blue)[TIME SLICING BETWEEN QUEUES] \
      #v(4pt)
      #block(width: 100%, fill: o-blue-soft, stroke: 0.6pt + o-blue, radius: 2pt, inset: (x: 5pt, y: 5pt))[
        #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[Foreground — RR (80% of CPU time)] \
        #v(3pt)
        #block(width: 80%, height: 13pt, fill: o-blue, radius: 1.5pt)[#align(center + horizon)[#text(font: "DejaVu Sans", size: 6.6pt, fill: white, weight: "bold")[RR slices inside the 80% share]]]
      ]
      #v(3pt)
      #block(width: 100%, fill: o-warm, stroke: (paint: o-rust, thickness: 0.6pt, dash: "dashed"), radius: 2pt, inset: (x: 5pt, y: 5pt))[
        #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-rust)[Background — FCFS (20% of CPU time)] \
        #v(3pt)
        #grid(columns: (20%, 80%), column-gutter: 2pt,
          block(width: 100%, height: 13pt, fill: o-rust, radius: 1.5pt)[#align(center + horizon)[#text(font: "DejaVu Sans", size: 6.3pt, fill: white, weight: "bold")[20%]]],
          [#text(size: 7.2pt, fill: o-muted)[FCFS runs in its 20% share]],
        )
      ]
      #v(4pt)
      #text(size: 7.6pt)[Each queue runs its own algorithm; no queue monopolises the CPU, so fixed-priority starvation is avoided at the cost of giving foreground jobs less than 100% of the CPU.]
    ],
  )
]

A textbook example splits processes into five queues, highest to lowest priority: *system processes*, *interactive processes*, *interactive editing processes*, *batch processes* and *student processes*. With fixed priority, no batch or student process runs while a higher queue is nonempty; time slicing guarantees each queue some CPU time instead.

#pitfall[
  In *multilevel queue* scheduling a process is *permanently assigned* to a queue — it cannot move between queues. Moving between queues is the defining feature of *multilevel feedback queue* scheduling, which is covered next. So the statement "multilevel queue scheduling allows processes to move between queues" is *false* (Midterm 2026 Q1). Another common error is assuming that every queue uses the same algorithm; each queue may have its own.
]

=== 6.3.6 Multilevel Feedback Queue Scheduling

*Multilevel feedback queue (MFQ)* scheduling removes the permanent-assignment restriction: a process can *move between queues*. It is the most flexible scheduling algorithm, and also the most complex, because the scheduler must be configured by specifying:

- the number of queues;
- the scheduling algorithm for each queue;
- the method used to determine when to *upgrade* a process to a higher-priority queue (aging);
- the method used to determine when to *demote* a process to a lower-priority queue;
- the method used to determine which queue a process enters when it needs the CPU (usually the highest-priority queue).

A typical MFQ uses *demotion* for CPU-bound processes and *promotion* for waiting processes. A process that uses its entire quantum in a high-priority queue is moved down; a process that waits too long in a lower queue is aged upward.

#diagram(caption: [A three-queue multilevel feedback queue. New processes enter Q0 (RR, q = 8 ms). A process that does not finish within its quantum is demoted to Q1 (RR, q = 16 ms), and if it still exceeds its quantum it is demoted to Q2 (FCFS). A process that waits too long is promoted back up (aging). The CPU scheduler always prefers the highest nonempty queue.])[
  #grid(
    columns: (1fr, auto, 1fr, auto, 1fr, auto, 0.72fr),
    column-gutter: 5pt,
    row-gutter: 8pt,
    align: horizon,
    block(width: 100%, fill: o-blue-soft, stroke: 0.7pt + o-blue, radius: 2pt, inset: (x: 5pt, y: 6pt))[
      #align(center)[#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-blue)[Q0 — highest] \ #text(size: 7.8pt)[RR, quantum 8 ms]]
    ],
    harr(label: "demote"),
    block(width: 100%, fill: o-green-soft, stroke: 0.7pt + o-green, radius: 2pt, inset: (x: 5pt, y: 6pt))[
      #align(center)[#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-green)[Q1 — middle] \ #text(size: 7.8pt)[RR, quantum 16 ms]]
    ],
    harr(label: "demote"),
    block(width: 100%, fill: o-warm, stroke: 0.7pt + o-rust, radius: 2pt, inset: (x: 5pt, y: 6pt))[
      #align(center)[#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-rust)[Q2 — lowest] \ #text(size: 7.8pt)[FCFS]]
    ],
    [#text(size: 9pt, fill: o-muted)[⇨]],
    obox("CPU", [always runs the\nhighest nonempty\nqueue first], fill: white, sc: o-muted),
  )
  #v(3pt)
  #grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 10pt,
    align: center,
    [#text(size: 7.5pt, fill: o-green)[⇠ promotion by aging: a process that waits too long in Q1 or Q2 moves up, so it cannot starve]],
    [#text(size: 7.5pt, fill: o-blue)[new process enters at the top: Q0]],
    [#text(size: 7.5pt, fill: o-rust)[a process that uses its whole quantum without finishing moves down: Q0 → Q1 → Q2]],
  )
]

A new process enters Q0 (RR, q = 8 ms); if it finishes within 8 ms it leaves, otherwise it uses the full 8 ms and moves to Q1 (RR, q = 16 ms), and if it uses all 16 ms it drops to Q2 (FCFS). A CPU-bound job therefore reaches Q2 after 24 ms of CPU, while short interactive jobs are served quickly from Q0 — MFQ approximates SJF/SRTF without knowing burst lengths in advance. The cost is complexity: tuning the parameters and setting aging thresholds so that a stream of short high-priority arrivals cannot delay low-queue jobs for ever.

#keypoint[
  *Multilevel queue vs multilevel feedback queue.* Multilevel queue: fixed partition, processes *cannot* move, low complexity, possible starvation under fixed priority. Multilevel feedback queue: processes *can* move up or down, provides aging and approximates shortest-job behaviour, but has many tunable parameters and is the most complex algorithm in the chapter.
]

#exam-note[
  *Final 2025 Q1 \#12 (p. 1).* The MLFQ objective concerns grouping by CPU-burst behavior; distinguish this adaptive feedback policy from a fixed multilevel queue. Sources: *OS Final 2025.pdf*, p. 1 · Silberschatz 9e §6.3.6, pp. 275–276 · Lecture 05 slides 29–33.
]

=== Side-by-side comparison on the five-process set

#dtable(
  caption: [All five algorithms on one process set (times in ms). Averages are over P1–P5. The priority row is the nonpreemptive variant; its preemptive variant gives average turnaround 10.80, waiting 7.00 and response 5.40.],
  columns: (1.15fr, 0.62fr, 0.75fr, 0.78fr, 0.8fr, 1.45fr, 1.35fr),
  header: ("Algorithm", "Preempt?", "Avg TAT", "Avg wait", "Avg resp", "Starvation?", "Key property"),
  rows: (
    ([FCFS], [No], [11.00], [7.20], [7.20], [No, but convoy effect], [FIFO; simple; long job delays short ones]),
    ([SJF (nonpre)], [No], [10.00], [6.20], [6.20], [Yes — long jobs], [Optimal average wait if all present at once]),
    ([SRTF], [Yes], [8.00], [4.20], [1.60], [Yes — long jobs], [Preemptive SJF; best wait/TAT/response here]),
    ([Priority (nonpre)], [No], [11.60], [7.80], [7.80], [Yes — low priority], [Priority order; aging prevents starvation]),
    ([RR, q = 2], [Yes], [12.40], [8.60], [2.40], [No — bounded wait], [Best response class; q trades response against overhead]),
  ),
)

*The comparison is workload-dependent — do not memorise it as a universal ranking.* On this set SRTF wins on average waiting and turnaround, RR gives the best response among non-SJF algorithms, and FCFS beats RR on waiting/turnaround while losing badly on response. On other arrivals the rows can reorder. What transfers between problems is the *method*: draw the Gantt chart, compute each process's turnaround as completion − arrival, subtract its burst to get waiting, and confirm the sum before dividing by the number of processes.

#source-note[Sources: Silberschatz 9e §6.3.5–6.3.6 pp. 273–276 (Figures 6.6–6.7) · Lecture 05 slides 29–33 (deck labels 6.29–6.33).]

// =============================================================================
*Outside the syllabus:* Section 6.4 (Thread Scheduling), Section 6.6 (Real-Time CPU Scheduling) and Section 6.7 (Operating-System Examples) are not part of the syllabus and are not covered in this guide.

// =============================================================================
== 6.5 Multiple-Processor Scheduling

When a computer has more than one CPU, scheduling becomes harder: the OS must decide not only *which* process runs but also *on which processor*. Multiple processors can execute several processes in parallel, which improves throughput and lets a single process's threads run simultaneously — but it adds questions of where scheduling decisions are made, where a process is allowed to run, and how work is kept balanced.

=== Asymmetric versus symmetric multiprocessing

#definition(title: "Asymmetric and symmetric multiprocessing")[
  *Asymmetric multiprocessing (AMP):* one processor (the master) controls the system and makes all scheduling decisions, runs kernel code and I/O; the other processors execute only user code. *Symmetric multiprocessing (SMP):* every processor is self-scheduling — each processor runs the scheduler and picks a process to execute, either from a shared ready queue or from its own private queue. All modern general-purpose operating systems support SMP.
]

#diagram(caption: [Asymmetric versus symmetric multiprocessing. Left: a single master processor schedules work for the other processors, which run only user code; the master can become a bottleneck. Right: in SMP every processor runs the scheduler and takes work from the ready queue itself.])[
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 14pt,
    [
      #align(center)[#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-rust)[ASYMMETRIC MULTIPROCESSING]] \
      #v(3pt)
      #align(center)[#obox("Master processor", [kernel + scheduler + I/O], fill: o-warm, sc: o-rust)]
      #align(center)[#varr(label: "assigns work")]
      #grid(
        columns: (1fr, 1fr, 1fr), column-gutter: 4pt,
        obox("CPU 1", [user code], fill: white, sc: o-muted),
        obox("CPU 2", [user code], fill: white, sc: o-muted),
        obox("CPU 3", [user code], fill: white, sc: o-muted),
      )
      #v(4pt)
      #text(size: 7.5pt)[One processor makes every decision; it can become a bottleneck, while the others only execute user processes.]
    ],
    [
      #align(center)[#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-blue)[SYMMETRIC MULTIPROCESSING (SMP)]] \
      #v(3pt)
      #align(center)[#obox("Ready queue", [shared queue, or one private queue per CPU], fill: o-green-soft, sc: o-green)]
      #align(center)[#varr(label: "each CPU selects")]
      #grid(
        columns: (1fr, 1fr, 1fr), column-gutter: 4pt,
        obox("CPU 0", [scheduler], fill: o-blue-soft, sc: o-blue),
        obox("CPU 1", [scheduler], fill: o-blue-soft, sc: o-blue),
        obox("CPU 2", [scheduler], fill: o-blue-soft, sc: o-blue),
      )
      #v(4pt)
      #text(size: 7.5pt)[Every processor is self-scheduling, either from a common ready queue or from its own private queue. This is what modern general-purpose OSs implement.]
    ],
  )
]

With a *common ready queue*, an idle processor simply takes the next ready process (or pulls one from another processor's queue); with *per-processor queues*, each processor usually uses only its own queue and a balancer or idle processors move work to keep the queues even. Per-processor queues keep a process on the same CPU more often (helping caches), whereas a common queue balances load naturally but may cause more migration.

=== Processor affinity

A process builds up a *warm cache* and translation lookaside buffer (TLB) entries on the processor it runs on; migrating it invalidates or reloads them. *Processor affinity* is the scheduling property that tries to keep a process on the same processor.

#definition(title: "Processor affinity")[
  *Soft affinity* — the OS attempts to keep a process on the same processor, but may migrate it. *Hard affinity* — the process restricts itself to a specified subset of processors (e.g. `sched_setaffinity` on Linux). *NUMA* systems make affinity more important: local memory is faster than memory attached to another CPU, so the scheduler prefers processors near the process's memory.
]

=== Load balancing

*Load balancing* tries to distribute work evenly across all processors so that no processor sits idle with a queue of ready processes while another is overloaded. It is especially important on SMP systems with per-processor queues, where a queue can become empty while another queue has waiting tasks. There are two ways to move work:

- *Push migration* — a specific periodic task checks the load on each processor; if it finds an imbalance, it *pushes* ready processes from the overloaded processor to a less busy or idle processor.
- *Pull migration* — an *idle* processor *pulls* a waiting process from a busy processor's ready queue.

Push and pull migration are not mutually exclusive; an OS may use both (Linux does, for example). Load balancing and processor affinity pull in opposite directions: migrating a process balances the queues, but loses the cache/TLB benefits of staying on the same processor. Modern schedulers use affinity-aware balancing heuristics.

#diagram(caption: [Processor affinity and load balancing. Top: per-processor run queues — CPU 0 is overloaded while CPU 2 is idle, and P1 is hard-affined to CPU 0 so the balancer must not move it. Bottom: push migration (a periodic task moves ready work off the overloaded CPU) and pull migration (an idle CPU takes a waiting task from a busy CPU's queue).])[
  #grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 8pt,
    [
      #block(width: 100%, fill: o-warm, stroke: 0.6pt + o-rust, radius: 2pt, inset: (x: 5pt, y: 5pt))[
        #text(font: "DejaVu Sans", size: 6.9pt, weight: "bold", fill: o-rust)[CPU 0 — overloaded] \
        #v(2pt)
        #box(inset: (x: 3pt, y: 1.5pt), radius: 1.5pt, stroke: 0.6pt + o-rust, fill: white)[P1 · pinned] #h(2pt)
        #box(inset: (x: 3pt, y: 1.5pt), radius: 1.5pt, stroke: 0.6pt + o-rust, fill: white)[P2] #h(2pt)
        #box(inset: (x: 3pt, y: 1.5pt), radius: 1.5pt, stroke: 0.6pt + o-rust, fill: white)[P3]
      ]
      #v(2pt)
      #text(size: 7.2pt, fill: o-muted)[P1 hard-affined to CPU 0; P2 and P3 are movable]
    ],
    [
      #block(width: 100%, fill: o-blue-soft, stroke: 0.6pt + o-blue, radius: 2pt, inset: (x: 5pt, y: 5pt))[
        #text(font: "DejaVu Sans", size: 6.9pt, weight: "bold", fill: o-blue)[CPU 1 — busy] \
        #v(2pt)
        #box(inset: (x: 3pt, y: 1.5pt), radius: 1.5pt, stroke: 0.6pt + o-blue, fill: white)[P4]
      ]
      #v(2pt)
      #text(size: 7.2pt, fill: o-muted)[one running task]
    ],
    [
      #block(width: 100%, fill: o-green-soft, stroke: (paint: o-green, thickness: 0.6pt, dash: "dashed"), radius: 2pt, inset: (x: 5pt, y: 5pt))[
        #text(font: "DejaVu Sans", size: 6.9pt, weight: "bold", fill: o-green)[CPU 2 — idle] \
        #v(2pt)
        #text(size: 7.6pt, fill: o-muted)[queue empty]
      ]
      #v(2pt)
      #text(size: 7.2pt, fill: o-muted)[should receive P2 or P3]
    ],
  )
  #v(6pt)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 10pt,
    [
      #block(width: 100%, fill: o-blue-soft, stroke: 0.5pt + o-blue, radius: 2pt, inset: (x: 6pt, y: 5pt))[
        #text(size: 7.8pt)[*→ Push migration:* a periodic balancer detects the imbalance and pushes P2 (not pinned P1) from CPU 0 to CPU 2.]
      ]
    ],
    [
      #block(width: 100%, fill: o-green-soft, stroke: 0.5pt + o-green, radius: 2pt, inset: (x: 6pt, y: 5pt))[
        #text(size: 7.8pt)[*← Pull migration:* CPU 2, finding its own queue empty, pulls a waiting task such as P3 from CPU 0.]
      ]
    ],
  )
  #v(5pt)
  #block(width: 100%, fill: white, stroke: 0.5pt + o-muted, radius: 2pt, inset: (x: 6pt, y: 4pt))[
    #align(center)[#text(size: 7.8pt)[*Tension:* load balancing moves tasks to even out the queues, while processor affinity wants to keep a task on the CPU whose cache/TLB it has warmed. Soft affinity yields under load; hard affinity forbids moving the pinned task.]]
  ]
]

#pitfall[
  *Load balancing ≠ affinity.* Balancing improves utilisation by moving processes; affinity improves speed by *not* moving them. Hard affinity is a restriction the process requests (a mask of allowed CPUs); soft affinity is only a preference the OS may override. With a *common ready queue*, load balancing is largely automatic because whichever CPU is free takes the next process, but affinity still matters for cache performance.
]

#exam-note[
  *Final 2025 Q1 \#4 (p. 1).* Processor affinity does not make load balancing unnecessary: a scheduler may migrate a task to reduce queue imbalance, trading some cache/TLB locality. Sources: *OS Final 2025.pdf*, p. 1 · Silberschatz 9e §6.5, pp. 278–281 · Lecture 05 slides 34–36.
]

=== Multicore processors and multithreaded cores

A *multicore processor* places several processor cores on the same physical chip. Each core maintains its own architectural state (registers, program counter) and therefore appears to the operating system as a separate physical processor. An SMP system built from multicore chips is faster and consumes less power than one in which every processor is a separate chip. Multicore does, however, complicate scheduling, because the cores share caches and memory bandwidth and the OS must decide both which software thread runs and which core runs it.

The key hardware problem is the *memory stall*. When a processor accesses memory (especially on a cache miss), it can spend a large fraction of its time — the book notes up to 50% — waiting for the data to become available. A *multithreaded processor core* remedies this by assigning *two or more hardware threads* to a single core: when one hardware thread stalls waiting for memory, the core switches to another hardware thread and keeps its execution units busy.

From the operating system's point of view, each *hardware thread* appears as a separate *logical processor* that can run a software thread. Thus a dual-threaded, dual-core chip presents *four* logical processors to the OS. The UltraSPARC T3 has 16 cores per chip and 8 hardware threads per core, so the OS sees $16 times 8 = 128$ logical processors.

#diagram(caption: [Multicore and multithreading (after Figures 6.10 and 6.11). Left: one dual-core, dual-threaded chip — each core has two hardware threads (architectural state: registers and program counter), shares a last-level cache and main memory, and appears to the OS as two logical processors, so the chip presents four logical processors in total. Right: two hardware threads on one core over time, with C = compute cycle and M = memory-stall cycle. When thread 0 is stalled on memory, thread 1 can compute, hiding the stall.])[
  #grid(
    columns: (1fr, 1.1fr),
    column-gutter: 14pt,
    [
      #align(center)[#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-blue)[ONE DUAL-CORE, DUAL-THREADED CHIP]] \
      #v(4pt)
      #block(width: 100%, stroke: 0.8pt + o-ink, radius: 3pt, inset: (x: 6pt, y: 6pt))[
        #grid(
          columns: (1fr, 1fr),
          column-gutter: 6pt,
          ..(("CORE 0",), ("CORE 1",)).map(c => block(width: 100%, fill: o-blue-soft, stroke: 0.6pt + o-blue, radius: 2pt, inset: (x: 4pt, y: 4pt))[
            #align(center)[#text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[#c.at(0)]]
            #v(2pt)
            #grid(
              columns: (1fr, 1fr), column-gutter: 3pt,
              block(width: 100%, fill: white, stroke: 0.5pt + o-blue, radius: 1.5pt, inset: 2pt)[#align(center)[#text(font: "DejaVu Sans", size: 5.9pt)[HW thread 0]]],
              block(width: 100%, fill: white, stroke: 0.5pt + o-blue, radius: 1.5pt, inset: 2pt)[#align(center)[#text(font: "DejaVu Sans", size: 5.9pt)[HW thread 1]]],
            )
            #v(2pt)
            #align(center)[#text(font: "DejaVu Sans", size: 5.8pt, fill: o-muted)[registers · PC · L1/L2]]
          ]),
        )
        #v(5pt)
        #block(width: 100%, fill: o-green-soft, stroke: 0.6pt + o-green, radius: 2pt, inset: (x: 5pt, y: 3pt))[
          #align(center)[#text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-green)[shared last-level cache (L3)]]
        ]
        #v(3pt)
        #block(width: 100%, fill: white, stroke: 0.6pt + o-muted, radius: 2pt, inset: (x: 5pt, y: 3pt))[
          #align(center)[#text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-muted)[main memory]]
        ]
      ]
      #v(4pt)
      #block(width: 100%, fill: o-warm, stroke: 0.5pt + o-rust, radius: 2pt, inset: (x: 5pt, y: 4pt))[
        #align(center)[#text(size: 7.4pt)[The OS sees *4 logical processors* and schedules a software thread on each one.]]
      ]
    ],
    [
      #align(center)[#text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-blue)[TWO HARDWARE THREADS ON ONE CORE]] \
      #v(5pt)
      #let t0 = ("C", "C", "M", "M", "C", "C", "M", "M", "C", "C", "M", "M")
      #let t1 = ("M", "M", "C", "C", "M", "M", "C", "C", "M", "M", "C", "C")
      #let cyc(v) = block(
        width: 100%, height: 15pt,
        fill: if v == "C" { o-blue-soft } else { o-warm },
        stroke: 0.4pt + o-muted, radius: 1pt,
      )[#align(center + horizon)[#text(font: "DejaVu Sans", size: 6.3pt, weight: "bold", fill: if v == "C" { o-blue } else { o-rust })[#v]]]
      #grid(
        columns: (44pt,) + (1fr,) * 12,
        column-gutter: 1.5pt,
        row-gutter: 3pt,
        align: horizon,
        [#text(font: "DejaVu Sans", size: 6.7pt, weight: "bold", fill: o-blue)[thread 0]], ..t0.map(cyc),
        [#text(font: "DejaVu Sans", size: 6.7pt, weight: "bold", fill: o-rust)[thread 1]], ..t1.map(cyc),
      )
      #v(3pt)
      #align(right)[#text(font: "DejaVu Sans", size: 6.2pt, fill: o-muted)[time →]]
      #v(3pt)
      #grid(
        columns: (auto, 1fr),
        column-gutter: 4pt,
        row-gutter: 2pt,
        align: horizon,
        block(width: 10pt, height: 9pt, fill: o-blue-soft, stroke: 0.4pt + o-muted, radius: 1pt)[], [#text(size: 7.2pt)[C — compute cycle (useful work)]],
        block(width: 10pt, height: 9pt, fill: o-warm, stroke: 0.4pt + o-muted, radius: 1pt)[], [#text(size: 7.2pt)[M — memory stall (waiting for data)]],
      )
      #v(4pt)
      #text(size: 7.6pt)[While thread 0 is in an M cycle, thread 1 issues its C cycles — the core keeps executing instead of sitting idle waiting for memory.]
    ],
  )
]

#dtable(
  caption: [The two ways a core can multithread (book §6.5.4).],
  columns: (1.15fr, 1.45fr, 1.6fr),
  header: ("Style", "When it switches threads", "Cost and notes"),
  rows: (
    ([*Coarse-grained*], [A thread runs until a long-latency event such as a memory stall occurs; then the core switches to another thread.], [Switching cost is *high*: the instruction pipeline must be flushed before the other thread starts filling it again.]),
    ([*Fine-grained* (interleaved)], [Switches at a much finer granularity — typically at the boundary of an instruction cycle.], [The architecture includes thread-switching logic, so switching cost is *small*; the core interleaves threads continuously.]),
  ),
)

*Two levels of scheduling.* The *OS* chooses which software thread runs on each hardware thread (logical processor), using any algorithm from §6.3; the *core* then decides which of its hardware threads actually executes. The UltraSPARC T3 round-robins its 8 hardware threads per core, and the dual-core Intel Itanium keeps two hardware-managed threads per core, each with a dynamic urgency from 0 to 7, and runs the thread with the higher urgency when a switch event occurs.

#keypoint[
  Multicore puts more than one core on one chip; hardware multithreading puts more than one hardware thread on one core. The OS sees *logical processors* (cores × hardware threads per core), and each logical processor is scheduled like a separate CPU. A dual-threaded core does *not* double compute power — its threads share the execution units — but it hides memory stalls and improves utilisation.
]

#pitfall[
  Do not confuse *hardware threads* (logical processors inside a core, this section) with the *software threads* of Chapter 4. The OS schedules software threads; the hardware core schedules its hardware threads onto the execution pipeline. Also, multicore CPUs are not "free parallel speed-up": threads on different cores share caches and memory bandwidth, so a memory-bound workload can still stall, and processor affinity now applies to *logical processors*. Load balancing counts logical processors, not just physical cores.
]

#source-note[Sources: Silberschatz 9e §6.5 pp. 278–283 (Figure 6.9 NUMA, 6.10 memory stall, 6.11 multithreaded multicore; asymmetric/symmetric, affinity and load balancing are prose) · Lecture 05 slides 34–36 (deck labels 6.34–6.36 — the lecture deck stops before the book's §6.5.4 multicore material; that part is from the book only).]

// =============================================================================
== 6.8 Algorithm Evaluation

How do we select a CPU-scheduling algorithm for a particular system? There are many algorithms, each with its own parameters, and "best" depends on what we value. The first step is therefore to *define the selection criteria* — for example, maximize CPU utilization subject to a maximum response time of 1 second, or maximize throughput subject to average turnaround being linear in total execution time. Once the criteria are fixed, we evaluate candidate algorithms with one (or more) of four methods: *deterministic modeling*, *queueing models*, *simulations* and *implementation*. They trade off accuracy against cost and effort.

#diagram(caption: [The four algorithm-evaluation methods. Deterministic modeling and queueing models are types of analytic evaluation (formulas/numbers); simulations model the system in software; implementation measures a real OS. Moving left to right generally increases realism and accuracy but also cost, complexity and time.])[
  #let method-box(title, sub, input, output, fill, sc) = block(width: 100%, fill: fill, stroke: 0.7pt + sc, radius: 2pt, inset: (x: 5pt, y: 5pt))[
    #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: sc)[#title] \
    #text(font: "DejaVu Sans", size: 6.1pt, fill: o-muted)[#sub] \
    #v(3pt)
    #text(size: 7.2pt)[*Input:* #input] \
    #text(size: 7.2pt)[*Output:* #output]
  ]
  #grid(
    columns: (1fr, 1fr, 1fr, 1fr),
    column-gutter: 6pt,
    method-box("Deterministic modeling", "ANALYTIC", [fixed workload], [exact numbers for that workload], o-blue-soft, o-blue),
    method-box("Queueing models", "ANALYTIC", [arrival + service distributions], [utilisation, queue length, wait; Little's law], o-green-soft, o-green),
    method-box("Simulations", "SOFTWARE MODEL", [random distributions or trace tape], [performance statistics], o-warm, o-rust),
    method-box("Implementation", "REAL SYSTEM", [real algorithm in a real OS], [measured real performance], rgb("#efeaf7"), rgb("#5b4a86")),
  )
  #v(5pt)
  #block(width: 100%, fill: o-blue-soft, stroke: 0.5pt + o-blue, radius: 2pt, inset: (x: 6pt, y: 4pt))[
    #align(center)[#text(size: 7.8pt)[*Cheaper, faster, less realistic* #h(5pt) #text(fill: o-muted)[→] #h(5pt) *costlier, slower, closer to reality, more accurate*]]
  ]
]

#dtable(
  caption: [Advantages and disadvantages of the four scheduling-evaluation methods (book §6.8).],
  columns: (1.05fr, 1.55fr, 1.35fr, 1.65fr),
  header: ("Method", "How it works", "Advantages", "Disadvantages"),
  rows: (
    ([*Deterministic modeling*], [Apply each algorithm to one fixed workload (exact arrivals and bursts) and average the waiting times.], [Simple, fast and exact for that workload; directly compares algorithms and shows trends.], [Needs exact input; conclusions hold *only* for that workload, not in general.]),
    ([*Queueing models*], [Model CPU and devices as servers with arrival/service distributions; compute averages analytically with Little's law $n = lambda W$.], [Analytic; no fixed process list; valid for any algorithm and arrival distribution.], [Only limited algorithms and distributions are solvable; hard maths; tractable but unrealistic assumptions; results are approximations.]),
    ([*Simulations*], [Software model of the system driven by random-number distributions or a *trace tape* from a real system; collect statistics.], [More accurate; a trace compares algorithms on the same real input sequence; models complex behaviour.], [Expensive (hours of CPU); trace tapes need large storage; simulator hard to design and debug; distribution-driven runs ignore event order.]),
    ([*Implementation*], [Code the algorithm in the real OS and run real workloads under real conditions.], [The *only completely accurate* evaluation of real performance.], [Highest cost: coding, OS modification and user reaction; users adapt and change the environment; tuning may not generalise.]),
  ),
)

=== 6.8.1 Deterministic modeling

*Deterministic modeling* is one type of *analytic evaluation*: using the given algorithm and the given workload to produce a formula or number. Take a particular predetermined workload and compute the performance of each algorithm on it.

#example(title: "The textbook's deterministic-modeling comparison")[
  Five processes all arrive at time 0 in the order P1–P5 with burst times P1 = 10, P2 = 29, P3 = 3, P4 = 7, P5 = 12 ms.

  #diagram(caption: [Deterministic modeling: the same five-process workload scheduled by FCFS, nonpreemptive SJF and RR with quantum 10. The average waiting times are 28 ms, 13 ms and 23 ms respectively.])[
    #let evrow(lbl, segs) = grid(
      columns: (112pt, 1fr),
      column-gutter: 6pt,
      align: (right + horizon, left + horizon),
      [#text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[#lbl]],
      gantt(segs),
    )
    #evrow("FCFS — avg wait 28 ms", (("P1", 10, c-p1), ("P2", 29, c-p2), ("P3", 3, c-p3), ("P4", 7, c-p4), ("P5", 12, c-p5)))
    #v(5pt)
    #evrow("SJF — avg wait 13 ms", (("P3", 3, c-p3), ("P4", 7, c-p4), ("P1", 10, c-p1), ("P5", 12, c-p5), ("P2", 29, c-p2)))
    #v(5pt)
    #evrow("RR q=10 — avg wait 23 ms", (("P1", 10, c-p1), ("P2", 10, c-p2), ("P3", 3, c-p3), ("P4", 7, c-p4), ("P5", 10, c-p5), ("P2", 10, c-p2), ("P5", 2, c-p5), ("P2", 9, c-p2)))
  ]

  *FCFS:* waiting times 0, 10, 39, 42, 49 → average $140 slash 5 = 28$ ms.
  *SJF:* order P3, P4, P1, P5, P2; waiting times 0, 3, 10, 20, 32 → average $65 slash 5 = 13$ ms.
  *RR (q = 10):* P1 runs 0–10; P2 10–20; P3 20–23 (done); P4 23–30 (done); P5 30–40; P2 40–50; P5 50–52 (done); P2 52–61 (done). Waiting = completion − burst (all arrived at 0): P1 0, P2 $61 - 29 = 32$, P3 20, P4 23, P5 $52 - 12 = 40$ → average $115 slash 5 = 23$ ms.

  SJF's average waiting time is less than half FCFS's, and RR falls in between. Deterministic modeling is simple, fast and exact *for this workload*; its weakness is that it requires exact input and says nothing about other workloads.
]

=== 6.8.2 Queueing models

On real systems the workload changes from day to day, so there is no fixed process list. What can be measured (or estimated) is the *distribution* of CPU and I/O bursts and the distribution of arrival times — often an exponential distribution described by its mean. The computer is then modelled as a *network of servers*: the CPU is a server with its ready queue, and each I/O device is a server with its device queue. Given arrival and service rates, queueing theory computes utilization, average queue length, average waiting time and so on. This area is called *queueing-network analysis*.

#definition(title: "Little's formula")[
  Let $n$ be the average queue length (excluding the process currently being serviced), $W$ the average waiting time in the queue, and $lambda$ the average arrival rate of new processes per unit time. In steady state, the number arriving during a process's wait equals the number leaving, so
  $ n = lambda W. $
  Little's formula is useful because it is *valid for any scheduling algorithm and arrival distribution*: knowing any two of $n$, $lambda$ and $W$ gives the third.
]

#example(title: "Using Little's formula")[
  If on average 7 processes arrive every second and there are normally 14 processes in the queue, then $W = n slash lambda = 14 slash 7 = 2$ seconds average waiting time per process. Conversely, if 4 processes arrive per second and each waits on average 3 seconds, the average queue length is $n = 4 times 3 = 12$ processes.
]

Queueing analysis has limits: only fairly limited classes of algorithms and distributions can be solved, the mathematics is hard, and assumptions are often mathematically tractable rather than realistic, so results are approximations.

=== 6.8.3 Simulations

To get a more accurate evaluation, build a *simulation*: a software model of the computer system with a clock variable that updates the state of devices, processes and the scheduler and gathers performance statistics. Its input is either *distribution-driven* — generated by a random-number generator (uniform, exponential, Poisson or empirical distributions) — or *trace-driven*, using a *trace tape* recorded from a real system. A trace gives an excellent comparison of algorithms on exactly the same real sequence of events; a distribution-driven simulation can be inaccurate because a frequency distribution says nothing about the *order* of successive events. Simulations are expensive: they can take hours of computer time, trace tapes need large storage, and designing, coding and debugging the simulator is a major task.

=== 6.8.4 Implementation

Even a simulation only models the system. The only *completely accurate* evaluation is to *implement* the algorithm: code it, put it in the real operating system and measure real workloads under real conditions. The price is high — coding the algorithm, modifying the OS and its data structures, and user reaction to a constantly changing system. The environment also changes as users adapt: if short processes are favoured, users may break large processes into smaller ones; if interactive processes are favoured, users may behave interactively. The book's example is a system that classified a process as interactive only if it used the terminal within a 1-second interval — so one programmer wrote an arbitrary character to the terminal every second or less to obtain high priority. Managers can tune parameters (e.g. Solaris `dispadmin`), but tuning may not generalise.

#exam-note[
  *Writing the 10-mark "evaluation methods" essay (Final 2024 Q2.1 style).* Structure: *(1) Set-up (≈1–2 marks):* define the selection criteria first (CPU utilization, throughput, turnaround, waiting, response), then evaluate candidates. *(2) Four methods (≈6–7 marks, about 1.5–2 each):* deterministic modeling, queueing models (write Little's law $n = lambda W$), simulations and implementation — for each, state what it is, its input/output, and at least *two pros and two cons*. *(3) Concrete detail:* fixed workload → exact average wait but only for that workload; trace tape → same real input sequence but expensive; implementation changes user behaviour (the fake terminal-output example). *(4) Conclusion (≈1 mark):* accuracy rises with cost and realism; use deterministic modeling for illustration and trends, queueing models for analytic estimates, simulation for realistic comparison, and implementation only for final validation. Marks are in the pros and cons, not a bare list of names.
]

#source-note[Sources: Silberschatz 9e §6.8 pp. 300–304 (Figure 6.25) · Lecture 05 slides 37–44 (deck labels 6.37–6.44).]

// =============================================================================
== Exam focus

Chapter 6 is examined as *numerical scheduling problems* (Gantt chart → average waiting, turnaround or response) and *conceptual items* (MCQ, T/F, evaluation essay); speed and accuracy on the Gantt chart matter most.

=== Checklist for any scheduling calculation

1. *Read the fine print.* Copy arrival, burst and priority; note the quantum, preemptive vs nonpreemptive, priority direction (lower number = higher priority here) and tie rule.
2. *Draw the Gantt chart event by event.* At each arrival, ask whether a preemptive rule (SRTF, preemptive priority) switches the CPU. For RR, track the ready queue; a process with burst < quantum finishes before its slice expires.
3. *Apply ties consistently.* Same burst or priority → earlier arrival first. SRTF preempts only if the new remaining time is *strictly shorter*. In RR (Lab 4 rule), an arrival at quantum expiry queues ahead of the preempted process; state your rule.
4. *Build the per-process table.* Record arrival A, burst B, first run S, completion C, then
   $ T_"turnaround" = C - A, quad T_"waiting" = T_"turnaround" - B, quad T_"response" = S - A. $
   For a preempted process, C ends its *last* slice and S starts its *first* slice.
5. *Average and label.* Sum each column, divide by the number of processes, keep two decimals and write the unit (ms). Show the sums to catch slips.
6. *Sanity-check.* Waiting ≥ 0; response ≤ waiting; $sum T_"turnaround" = sum C - sum A$; final completion = total bursts + idle gaps.

#pitfall[
  *Seven common lost marks:* (1) calling completion − arrival "waiting" (it is turnaround) or adding the burst; (2) forgetting to preempt at an arrival in SRTF; (3) reversing the priority direction; (4) in RR, finishing a process early only when burst < quantum, or mishandling an arrival at quantum expiry; (5) reading response time from completion instead of first run; (6) dividing by the wrong number of processes; (7) drawing a Gantt chart without time labels.
]

#exam-note[
  *Final 2025 Q5 (pp. 6–7).* The prompt prose says four algorithms, but the results grid lists six variants; calculate all six. The PDF has no answer key; the values below are recalculated from its process table. For RR, arrivals exactly at quantum expiry enter the queue before the expired process is re-enqueued. For SRTF, keep the running process on an equal-remaining-time tie. Nonpreemptive SJF order: P1 (0–8) → P4 (8–9) → P3 (9–11) → P2 (11–15). Use 120 minutes as the assumed duration for pacing the full paper.
]

#dtable(
  caption: [Recomputed Final 2025 Q5 averages from the four-process table (times in ms).],
  columns: (1.45fr, 1fr, 1fr),
  header: ("Scheduling variant", "Average TAT", "Average WT"),
  rows: (
    ([FCFS], [10.75], [7.00]),
    ([SJF, nonpreemptive], [9.25], [5.50]),
    ([SRTF], [6.50], [2.75]),
    ([Priority, nonpreemptive], [10.50], [6.75]),
    ([Priority, preemptive], [7.00], [3.25]),
    ([RR, q = 3], [9.75], [6.00]),
  ),
)

#source-note[Sources: *OS Final 2025.pdf*, pp. 6–7 · Silberschatz 9e §§6.2–6.3, pp. 265–273 · Lecture 05 slides 11–28 · Lab 4 — CPU Scheduling, same-time RR arrival rule.]

=== Exam question map

#dtable(
  caption: [Chapter 6 exam alignment. Questions are paraphrased by topic and format, not reproduced verbatim.],
  columns: (1.1fr, 1.75fr, 1.8fr),
  header: ("Exam item", "What it asks", "Where to revise / strategy"),
  rows: (
    ([Final 2023 Q3.61–64], [Four 1.5-mark parts on one four-process table: average waiting under FCFS, SRTF, RR (q = 2) and nonpreemptive priority (lower value = higher priority).], [§6.3.1–6.3.4. Practise all four Gantt charts on one table; write the average-waiting sum.]),
    ([Final 2024 Q2.3], [5-mark RR with q = 3 on four processes: average waiting and turnaround.], [§6.3.4. Completion is the end of the last slice; TAT = completion − arrival.]),
    ([Midterm 2026 Q4], [4-mark SRTF on four processes: average turnaround and waiting.], [§6.3.2 (SRTF). Compare remaining times at every arrival; draw Gantt + table.]),
    ([Final 2025 Q1 \#4, \#7, \#10, \#12–13 (p. 1); Q2 \#26–29 (p. 2)], [T/F and MCQ on processor affinity/load balancing, RR, large quantum, MLFQ, SRTF, scheduler vs dispatcher, preemption, aging and SJF burst prediction.], [§6.1, §6.3.2–6.3.4, §6.3.6 and §6.5. See the nearby Final 2025 callouts for the distinction tested by each item.]),
    ([Final 2025 Q5 (pp. 6–7)], [Four-process scheduling table; the grid requests six variants despite prose saying four.], [§6.2–6.3. Use the six-result table above, record tie rules, then compute each TAT and WT before averaging.]),
    ([Final 2024 Q2.1], [10-mark essay: evaluation methods for choosing a CPU scheduling algorithm, with advantages and disadvantages of each.], [§6.8 and its essay plan: all four methods with pros/cons, Little's law, trade-off conclusion.]),
    ([Final 2023 Q2 #42–46; Final 2024 Q1 #1–8], [MCQs: objectives; convoy effect (FCFS); SJF advantage; RR for time-sharing; dispatch latency; aging; large quantum → FCFS; response time → RR; multiprocessor challenges; preemptive vs nonpreemptive.], [§6.1–6.3 pitfalls and algorithm properties; §6.5 for multiprocessor challenges.]),
    ([Final 2023 T/F #19–22], [T/F: dispatch-latency definition; SJF minimizes average waiting; FCFS = RR with infinite quantum; multilevel queue starvation (false under fixed priority).], [§6.1; §6.3.2; §6.3.4; §6.3.5.]),
    ([Midterm 2026 Q1 #9–10], [T/F: multilevel queue lets processes move (false — MFQ does); throughput is time to execute one process (false — turnaround).], [§6.3.5 vs §6.3.6; §6.2.]),
    ([Lab 4 — CPU Scheduling], [Trace RR with quantum and context-switch overhead; compute waiting, turnaround, utilization; explain overhead's effect.], [§6.3.4 Lab 4 overhead table.]),
  ),
)

#keypoint[
  *One-line distinctions for T/F and MCQ items:* FCFS — nonpreemptive FIFO, convoy effect. SJF — shortest next burst, optimal average wait when all arrive together. SRTF — preemptive SJF, compares remaining time. Priority — starvation fixed by aging. RR — preemptive FCFS with a quantum, FCFS when q → ∞. Multilevel queue — fixed queues, no movement. MFQ — processes move between queues, uses aging. AMP — one master scheduler; SMP — every processor self-schedules. Multicore — several cores per chip; hardware multithreading — several threads per core sharing execution units.
]

#source-note[Sources: Silberschatz 9e §6.1–6.3, §6.5, §6.8 pp. 261–276, 278–283, 300–304 · Lecture 05 — CPU Scheduling (slides 4–44) · Lab 4 — CPU Scheduling · Final 2023 Q2, Q3; Final 2024 Q1, Q2; Midterm 2026 Q1, Q4. Past exam questions are paraphrased and all worked examples use the guide's own five-process set.]

