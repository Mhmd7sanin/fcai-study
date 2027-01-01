#import "../lib/os.typ": *

#show: os-guide-doc.with(
  chapter-label: "Chapter 5",
  title: "Process Synchronization",
  range: "Sections 5.1–5.7",
  description: "Why concurrent access to shared data goes wrong, how Peterson's solution, hardware atomics, mutex locks and semaphores put it right, and how the three classic synchronization problems are solved — with exam-ready pseudocode throughout.",
  lectures: "Lecture 04",
  exam-matters: "Pseudocode is explicitly examinable for this chapter (syllabus: MCQ, T/F, complete, problems and “pseudocode for Chapter 5”). Midterm 2026 Q3 (6 marks) asks Peterson's solution, the three critical-section requirements and its restriction; Midterms 2019 and 2021 (Q4) pair the no-busy-waiting semaphore implementation with the readers–writers solution; Midterm 2022 Q5 (6 marks) sets four readers–writers sub-questions. Final 2025 maps Q1 #1/#20, Q2 #30–32, and essays Q6/Q7 to readers–writers, critical sections, race conditions, mutex ownership and the bounded buffer.",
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

// Straight arrow between two points (coordinates are pt lengths), with a filled head.
#let seg-arrow(x1, y1, x2, y2, col: o-muted, w: 0.8pt, head: 5.5pt, dash: none, shaft: true) = {
  let X1 = x1 / 1pt
  let Y1 = y1 / 1pt
  let X2 = x2 / 1pt
  let Y2 = y2 / 1pt
  let H = head / 1pt
  let dx = X2 - X1
  let dy = Y2 - Y1
  let len = calc.sqrt(dx * dx + dy * dy)
  let ux = dx / len
  let uy = dy / len
  let ax = X2 - ux * H
  let ay = Y2 - uy * H
  let hw = H * 0.48
  let p2 = (ax - uy * hw, ay + ux * hw)
  let p3 = (ax + uy * hw, ay - ux * hw)
  if shaft {
    let mnx = calc.min(0.0, ax - X1)
    let mny = calc.min(0.0, ay - Y1)
    place(top + left, dx: (X1 + mnx) * 1pt, dy: (Y1 + mny) * 1pt,
      line(start: (-mnx * 1pt, -mny * 1pt), end: ((ax - X1 - mnx) * 1pt, (ay - Y1 - mny) * 1pt),
           stroke: (paint: col, thickness: w, dash: dash)))
  }
  let tx = calc.min(X2, p2.at(0), p3.at(0))
  let ty = calc.min(Y2, p2.at(1), p3.at(1))
  place(top + left, dx: tx * 1pt, dy: ty * 1pt,
    polygon(fill: col, stroke: none,
      ((X2 - tx) * 1pt, (Y2 - ty) * 1pt),
      ((p2.at(0) - tx) * 1pt, (p2.at(1) - ty) * 1pt),
      ((p3.at(0) - tx) * 1pt, (p3.at(1) - ty) * 1pt)))
}

// Centred fixed-size box at (x, y) inside a placed-diagram block.
#let cbox(x, y, w, h, body, fill: o-blue-soft, sc: o-blue, title: none) = place(top + left, dx: x - w / 2, dy: y - h / 2,
  box(width: w, height: h, inset: (x: 3pt, y: 1pt), radius: 2pt, stroke: 0.7pt + sc, fill: fill)[
    #align(center + horizon)[
      #if title != none [
        #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: sc)[#title] \
      ]
      #text(size: 7.4pt)[#body]
    ]
  ])

#let keycap(n) = box(inset: (x: 3.6pt, y: 1.4pt), radius: 8pt, fill: o-blue, stroke: none)[
  #text(font: "DejaVu Sans", size: 6.4pt, weight: "bold", fill: white)[#n]
]

// =============================================================================
== 5.1 Background

A *cooperating process* is one that can affect or be affected by other processes executing in the system. Cooperating processes either share a logical address space directly (both code and data, as threads do) or share data only through files or messages. Sharing speeds up computation and makes modular systems possible, but *concurrent access to shared data may result in data inconsistency*. A process may be interrupted at any point in its instruction stream, and on a multicore machine two instruction streams can even execute at the same instant. This chapter exists to make sure that concurrent or parallel execution never corrupts shared data.

=== The bounded-buffer counter: a first look at the problem

Section 3.4.1 built a bounded buffer that allowed at most `BUFFER_SIZE − 1` items. To fill *all* the buffers we add an integer `counter`, initialized to 0, incremented by the producer after it adds an item and decremented by the consumer after it removes one:

#code-block("
/* Producer */
while (true) {
    /* produce an item in next_produced */
    while (counter == BUFFER_SIZE)
        ;                          /* do nothing — buffer is full */
    buffer[in] = next_produced;
    in = (in + 1) % BUFFER_SIZE;
    counter++;
}

/* Consumer */
while (true) {
    while (counter == 0)
        ;                          /* do nothing — buffer is empty */
    next_consumed = buffer[out];
    out = (out + 1) % BUFFER_SIZE;
    counter--;
    /* consume the item in next_consumed */
}
", lang: "c")

Each routine is correct *on its own*. They fail when executed concurrently: suppose `counter = 5` and the producer executes `counter++` while the consumer executes `counter--`. Afterwards `counter` may be *4*, *5*, or *6* — only *5* is correct (the value obtained when the two statements execute separately).

The reason is that a high-level statement is not a single machine step. On a typical machine `counter++` becomes three instructions — load, add, store — and `counter--` becomes load, subtract, store:

#grid(
  columns: (1fr, 1fr),
  column-gutter: 14pt,
  [
    #block(width: 100%, inset: (x: 8pt, y: 5pt), radius: 2pt, stroke: 0.5pt + o-rule, fill: o-blue-soft)[
      #text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-blue)[`counter++` — producer] \
      #text(font: "DejaVu Sans Mono", size: 7.8pt)[register1 = counter \ register1 = register1 + 1 \ counter = register1]
    ]
  ],
  [
    #block(width: 100%, inset: (x: 8pt, y: 5pt), radius: 2pt, stroke: 0.5pt + o-rule, fill: o-warm)[
      #text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-rust)[`counter--` — consumer] \
      #text(font: "DejaVu Sans Mono", size: 7.8pt)[register2 = counter \ register2 = register2 − 1 \ counter = register2]
    ]
  ],
)

`register1` and `register2` may be the same physical register (an accumulator, say): the interrupt handler saves and restores register contents, so each process keeps its own value across the interleaving. The concurrent execution is therefore equivalent to *some sequential order* of the six lower-level statements in which the order inside each high-level statement is preserved.

#diagram(caption: [Race-condition interleaving timeline: `counter++` (producer, blue) and `counter--` (consumer, rust) starting from `counter = 5`. T4 writes 6, then T5 overwrites it with 4 — the final value is wrong.])[
  #let cell(body, fill: none, stroke: 0.5pt + o-rule) = block(
    width: 100%, height: 23pt, fill: fill, stroke: stroke, radius: 1.5pt, inset: (x: 2pt, y: 1.5pt),
  )[#align(center + horizon)[#text(font: "DejaVu Sans Mono", size: 6.4pt)[#body]]]
  #let dashcell = cell("", fill: white, stroke: (paint: o-rule, thickness: 0.4pt, dash: "dashed"))
  #grid(
    columns: (64pt, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr),
    column-gutter: 2.5pt,
    row-gutter: 3pt,
    align: horizon,
    [],
    ..range(6).map(t => align(center)[#text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: o-muted)[T#t]]),
    opill("Producer", fill: o-blue-soft, sc: o-blue),
    cell([register1 = \ counter], fill: o-blue-soft, stroke: 0.5pt + o-blue),
    cell([register1 = \ register1 + 1], fill: o-blue-soft, stroke: 0.5pt + o-blue),
    dashcell, dashcell,
    cell([counter = \ register1], fill: o-blue-soft, stroke: 0.5pt + o-blue),
    dashcell,
    opill("Consumer", fill: o-warm, sc: o-rust),
    dashcell, dashcell,
    cell([register2 = \ counter], fill: o-warm, stroke: 0.5pt + o-rust),
    cell([register2 = \ register2 − 1], fill: o-warm, stroke: 0.5pt + o-rust),
    dashcell,
    cell([counter = \ register2], fill: o-warm, stroke: 0.5pt + o-rust),
    text(font: "DejaVu Sans", size: 6.3pt, fill: o-muted)[registers],
    ..("r1 = 5", "r1 = 6", "r2 = 5", "r2 = 4", "—", "—").map(v => align(center)[#text(font: "DejaVu Sans Mono", size: 6.5pt, fill: o-muted)[#v]]),
    text(font: "DejaVu Sans", size: 6.3pt, fill: o-muted)[`counter`],
    ..range(6).map(i => {
      let v = ("5", "5", "5", "5", "6", "4 ✗").at(i)
      block(width: 100%, height: 16pt, radius: 1.5pt,
        fill: if i == 5 { o-warm } else if i == 4 { o-blue-soft } else { none },
        stroke: if i == 5 { 0.6pt + o-rust } else { none },
      )[#align(center + horizon)[#text(font: "DejaVu Sans Mono", size: 6.8pt, weight: if i >= 4 { "bold" } else { "regular" }, fill: if i == 5 { o-rust } else { o-ink })[#v]]]
    }),
  )
  #ocap[T5 is the last store: the consumer writes `register2` (4) over the producer's 6. The producer's new item is lost from the count. Expected: `counter = 5`. Reversing T4 and T5 gives the other wrong answer, 6.]
]

#definition(title: "Race condition")[
  A *race condition* is a situation in which several processes access and manipulate the same data concurrently and the outcome of the execution depends on the particular order in which the access takes place. To guard against it, only one process at a time may manipulate the shared data — the processes must be synchronized.
]

#example(title: "How often does the interleaving go wrong?")[
  Keep program order inside each high-level statement. The six machine steps can be interleaved in $binom(6,3) = 20$ orders (choose the three slots that belong to the producer). Running all 20 orders from `counter = 5` gives:

  #dtable(
    caption: [Outcome of all 20 interleavings of the six machine steps (`PP` = producer step, `C` = consumer step).],
    columns: (0.85fr, 0.8fr, 1.25fr, 2.2fr),
    header: ([Final `counter`], [Orders (of 20)], [Example order], [What happened]),
    rows: (
      ([*5* — correct], [2], [`PPPCCC`], [The producer finishes all three steps before the consumer starts (or `CCCPPP`): equivalent to sequential execution]),
      ([*4* — lost update], [9], [`PPCCPC` — the timeline above], [The consumer's store is the last store; both loaded 5, so the consumer's $5 - 1 = 4$ overwrites the producer's 6]),
      ([*6* — lost update], [9], [`PPCCCP`], [The producer's store is the last store; the producer's $5 + 1 = 6$ overwrites the consumer's 4]),
    ),
  )

  Only *2 of 20* orders (10%) are correct. With the same two statements but `counter` initialized to 1 (Lab 3), the possible final values are 0, 1 or 2 with the same 9 / 2 / 9 split — only 1 is correct.
]

#keypoint[
  A race condition is not "wrong code": every statement is correct when it runs alone. The bug is the *absence of mutual exclusion* on the shared variable — the outcome depends on timing. Notice also that `counter++` is one C statement but three machine steps, which is exactly why the interleaving exists.
]

#pitfall[
  *Race condition ≠ deadlock.* A race condition makes the *result* depend on timing; a deadlock makes processes wait forever. Also, `counter--` in the producer/consumer example is *not* the only bad interleaving: both lost-update directions (4 and 6) are wrong, and the slide's T0–T5 trace is just one of the 18 incorrect orders.
]

#source-note[Sources: Silberschatz 9e §5.1 pp. 203–206 (producer/consumer code, register interleaving, race-condition definition) · Lecture 04 slides 4–7 (deck labels 5.4–5.7) · Lab 3 — Synchronization (1).pdf, Theoretical part §1–2 · Midterm 2021 Q1.12, Final 2024 Q1.38.]

// =============================================================================
== 5.2 The Critical-Section Problem

Consider a system of $n$ processes ${P_0, P_1, ..., P_(n-1)}$. Each process has a segment of code, called its *critical section*, in which the process may be changing common variables, updating a table, writing a file, and so on. The important feature of the system is that when one process is executing in its critical section, *no other process* is allowed to execute in its critical section — no two processes are executing in their critical sections at the same time. The *critical-section problem* is to design a protocol that the processes can use to cooperate.

Each process must request permission to enter its critical section. The section of code implementing this request is the *entry section*; the critical section may be followed by an *exit section*; the remaining code is the *remainder section*.

#diagram(caption: [General structure of a typical process `Pi` (after Figure 5.1). Entry and exit sections bracket the critical section; the loop repeats for the lifetime of the process.])[
  #let sbox(title, sub, fill, sc) = block(width: 100%, height: 52pt, inset: (x: 4pt, y: 5pt), radius: 2pt, stroke: 0.8pt + sc, fill: fill)[
    #align(center)[#text(font: "DejaVu Sans", size: 7.3pt, weight: "bold", fill: sc)[#title]] \
    #align(center)[#text(size: 6.8pt)[#sub]]
  ]
  #grid(
    columns: (1fr, auto, 1fr, auto, 1fr, auto, 1fr),
    column-gutter: 2.5pt,
    align: horizon,
    sbox([entry section], [request permission: \ `wait(S)` / `acquire()` / set flag], o-blue-soft, o-blue),
    harr(),
    sbox([critical section], [changes shared state: \ common variables, table, file], o-warm, o-rust),
    harr(),
    sbox([exit section], [release permission: \ `signal(S)` / `release()`], o-green-soft, o-green),
    harr(),
    sbox([remainder section], [no shared-data access; \ other work], white, o-muted),
  )
  #v(5pt)
  #block(width: 100%, inset: (x: 8pt, y: 3.5pt), radius: 2pt, stroke: (paint: o-rule, thickness: 0.6pt, dash: "dashed"))[
    #align(center)[#text(font: "DejaVu Sans Mono", size: 7pt, fill: o-muted)[do {  entry section → critical section → exit section → remainder section  } while (true);]]
  ]
  #ocap[Only the critical section is protected; the protocol that makes that possible lives in the entry and exit sections.]
]

=== The three requirements

A solution to the critical-section problem must satisfy *all three* of the following requirements:

#dtable(
  caption: [The three requirements every critical-section solution must satisfy (§5.2, pp. 206–207).],
  columns: (0.95fr, 2.75fr, 1.35fr),
  header: ("Requirement", "Textbook definition", "A violation looks like"),
  rows: (
    ([*1. Mutual exclusion*], [If process `Pi` is executing in its critical section, then no other processes can be executing in their critical sections.], [Two processes inside their critical sections at once → shared data corruption]),
    ([*2. Progress*], [If no process is executing in its critical section and some processes wish to enter their critical sections, then only those processes that are not executing in their remainder sections can participate in deciding which will enter its critical section next, and this selection cannot be postponed indefinitely.], [Everyone waits for everyone else, or a process outside its remainder section blocks the decision → nobody enters although the CS is free]),
    ([*3. Bounded waiting*], [There exists a bound, or limit, on the number of times that other processes are allowed to enter their critical sections after a process has made a request to enter its critical section and before that request is granted.], [Other processes repeatedly overtake a waiting process → indefinite postponement / starvation]),
  ),
)

#keypoint[
  *Exam wording.* The lecture slides shorten Progress to: "if no process is executing in its critical section and there exist some processes that wish to enter their critical section, then the selection of the processes that will enter the critical section next cannot be postponed indefinitely." Both versions are accepted; the book version adds the clause that only processes *not executing in their remainder sections* take part in the decision. The requirements are checked under two assumptions: each process executes at a *nonzero speed*, and *no assumption* is made about the relative speed of the $n$ processes.
]

#pitfall[
  *The three requirements are not a menu.* Midterm 2019 T/F #10 claims that satisfying just one of the three requirements suffices — *false* — a valid solution must satisfy *all three*. Final 2024 Q1.48 asks which item is *not* a requirement: *Priority Inversion* (a scheduling phenomenon from §5.6.4) is the odd one out; the correct three are mutual exclusion, progress and bounded waiting.
]

#exam-note[
  *Final 2025 Q1 \#20 (p. 1) and Q6 (p. 7).* The T/F statement tests the meaning of the critical-section problem; the 5-mark essay asks for its definition and all three requirements. Use the textbook definitions, not the shorthand “allow concurrent execution.” Sources: *OS Final 2025.pdf*, pp. 1, 7 · Silberschatz 9e §5.2, pp. 206–207 · Lecture 04 slides 8–10.
]

=== Race conditions inside the kernel

Many kernel-mode processes may be active at the same time, so kernel code itself is subject to race conditions. The textbook's example is the kernel list of all open files, which must be modified when a file is opened or closed; two simultaneous opens could corrupt it. Memory-allocation structures, process lists and interrupt handling are other prone structures, and kernel developers must keep them race-free. Operating systems use one of two kernel designs:

- *Nonpreemptive kernel* — a process running in kernel mode cannot be preempted; it runs until it exits kernel mode, blocks, or voluntarily yields the CPU. Only one process is active in the kernel at a time, so a nonpreemptive kernel is essentially free from race conditions on kernel data structures.
- *Preemptive kernel* — a process may be preempted while it is running in kernel mode. It is more responsive (less risk that a kernel-mode process runs for an arbitrarily long time before relinquishing the processor) and more suitable for real-time programming, but it must be carefully designed to ensure that shared kernel data are free from race conditions — especially on SMP, where two kernel-mode processes can run simultaneously on different processors.

#source-note[Sources: Silberschatz 9e §5.2 pp. 206–207 (Figure 5.1, the three requirements, preemptive vs nonpreemptive kernels) · Lecture 04 slides 8–10 (deck labels 5.8–5.10) · Lab 3 — Synchronization (1).pdf, Theoretical part §1 · Midterm 2019 Q1.10, Midterm 2019b Q7, Midterm 2026 Q3, Final 2023 T/F, Final 2024 Q1.48.]

// =============================================================================
== 5.3 Peterson's Solution

*Peterson's solution* is a classic software-based solution to the critical-section problem. It is *restricted to two processes*, `P0` and `P1`, that alternate execution between their critical sections and remainder sections; when writing the code for `Pi`, `Pj` denotes the other process, so $j = 1 - i$. The solution assumes that the `load` and `store` instructions are *atomic* — they cannot be interrupted. The book's warning: because of the way modern computer architectures perform basic machine-language instructions such as load and store, there are no guarantees that Peterson's solution will work correctly on such architectures. It is still presented as a good algorithmic description of the problem because it illustrates the complexities of mutual exclusion, progress and bounded waiting.

The two processes share two variables:

- `int turn;` — indicates *whose turn* it is to enter the critical section: if `turn == i`, process `Pi` is allowed to enter.
- `boolean flag[2];` — indicates whether a process is *ready* to enter: `flag[i] = true` means `Pi` is ready.

#code-block("
/* Peterson's solution — structure of process Pi  (j = 1 - i) */
do {
    flag[i] = true;                      /* entry section: I want to enter     */
    turn = j;                            /* give the other process priority    */
    while (flag[j] && turn == j)         /* wait while Pj wants in AND it is   */
        ;                                /*   Pj's turn                        */

        /* critical section */

    flag[i] = false;                     /* exit section: I am no longer ready  */

        /* remainder section */
} while (true);
", lang: "c")

#diagram(caption: [Peterson's solution as two symmetric flows. Both processes perform the same six steps; the only difference is that `P0` uses `j = 1` and `P1` uses `j = 0`. A process enters only when its wait condition `flag[j] && turn == j` is false.])[
  #let scell(body, fill: white, sc: o-muted, txt-fill: o-ink, mono: true) = block(width: 100%, height: 21pt, inset: (x: 3pt, y: 2pt), radius: 2pt, stroke: 0.65pt + sc, fill: fill)[
    #align(center + horizon)[#text(font: if mono { "DejaVu Sans Mono" } else { "DejaVu Sans" }, size: if mono { 6.6pt } else { 7pt }, weight: if mono { "regular" } else { "bold" }, fill: txt-fill)[#body]]
  ]
  #let lrows = (
    ("flag[0] = true", o-blue-soft, o-blue, o-ink, true),
    ("turn = 1", o-blue-soft, o-blue, o-ink, true),
    ("while (flag[1] && turn == 1);", o-warm, o-rust, o-rust, true),
    ("critical section", o-warm, o-rust, o-rust, false),
    ("flag[0] = false", o-green-soft, o-green, o-ink, true),
    ("remainder section", white, o-muted, o-muted, false),
  )
  #let rrows = (
    ("flag[1] = true", o-warm, o-rust, o-ink, true),
    ("turn = 0", o-warm, o-rust, o-ink, true),
    ("while (flag[0] && turn == 0);", o-blue-soft, o-blue, o-blue, true),
    ("critical section", o-warm, o-rust, o-rust, false),
    ("flag[1] = false", o-green-soft, o-green, o-ink, true),
    ("remainder section", white, o-muted, o-muted, false),
  )
  #let mids = (
    keycap(1), keycap(2), keycap(3),
    text(font: "DejaVu Sans", size: 6.4pt, weight: "bold", fill: o-rust)[CS],
    keycap(5), keycap(6),
  )
  #grid(
    columns: (1fr, 22pt, 1fr),
    column-gutter: 3pt,
    row-gutter: 2.5pt,
    align: horizon,
    block(width: 100%, fill: o-blue-soft, stroke: 0.7pt + o-blue, radius: 2pt, inset: 4pt)[
      #align(center)[#text(font: "DejaVu Sans", size: 7.4pt, weight: "bold", fill: o-blue)[P0  (i = 0, j = 1)]]
    ],
    [],
    block(width: 100%, fill: o-warm, stroke: 0.7pt + o-rust, radius: 2pt, inset: 4pt)[
      #align(center)[#text(font: "DejaVu Sans", size: 7.4pt, weight: "bold", fill: o-rust)[P1  (i = 1, j = 0)]]
    ],
    ..{
      let out = ()
      for k in range(6) {
        let l = lrows.at(k)
        let r = rrows.at(k)
        out.push(scell(l.at(0), fill: l.at(1), sc: l.at(2), txt-fill: l.at(3), mono: l.at(4)))
        out.push(align(center)[#mids.at(k)])
        out.push(scell(r.at(0), fill: r.at(1), sc: r.at(2), txt-fill: r.at(3), mono: r.at(4)))
      }
      out
    },
  )
  #v(3pt)
  #block(width: 100%, inset: (x: 8pt, y: 4pt), radius: 2pt, fill: o-green-soft, stroke: 0.6pt + o-green)[
    #align(center)[#text(font: "DejaVu Sans", size: 7.1pt, fill: o-green)[*Entry test for `Pi`: gets in iff `flag[j] == false` OR `turn == i` — i.e. its `while` condition `flag[j] && turn == j` is false.*]]
  ]
  #ocap[Steps 1–2 entry section (shared `flag` and `turn`), step 3 wait, step 4 critical section, step 5 exit section, step 6 remainder section. The steps are numbered in the middle; both lanes use the same algorithm.]
]

=== How Peterson's solution works

To enter its critical section, `Pi` first sets `flag[i]` to `true` and then sets `turn` to `j`, asserting that if the other process wishes to enter, it can do so. If both processes try to enter at the same time, `turn` will be set to both `i` and `j` at roughly the same time; only one of these assignments lasts — the other occurs but is overwritten immediately — and the eventual value of `turn` decides which of the two processes is allowed to enter its critical section first. In short: *each process gives the other priority, and the last one to write `turn` waits.*

#example(title: "Both processes try to enter at the same time")[
  Initial state: `flag[0] = false`, `flag[1] = false`, `turn = 0`. The two processes are scheduled as follows:

  #dtable(
    caption: [Step-by-step trace of Peterson's solution when `P0` and `P1` both want to enter.],
    columns: (0.35fr, 1.75fr, 0.6fr, 0.6fr, 0.5fr, 1.2fr),
    header: ([Step], [Action], [`flag[0]`], [`flag[1]`], [`turn`], [Who can enter?]),
    rows: (
      ([0], [initial state], [false], [false], [0], [nobody is trying]),
      ([1], [`P0`: `flag[0] = true`], [true], [false], [0], [P0 is ready; P1 is not interested]),
      ([2], [`P1`: `flag[1] = true`], [true], [true], [0], [both are ready]),
      ([3], [`P0`: `turn = 1`], [true], [true], [1], [P0 gives priority to P1]),
      ([4], [`P1`: `turn = 0`], [true], [true], [0], [P1's write wins: `turn = 0`]),
      ([5], [`P0` tests `while (flag[1] && turn == 1)`], [true], [true], [0], [`turn == 1` is false → *P0 enters the critical section*]),
      ([6], [`P1` tests `while (flag[0] && turn == 0)`], [true], [true], [0], [both operands true → P1 spins; mutual exclusion holds]),
      ([7], [`P0` exits: `flag[0] = false`], [false], [true], [0], [P1's next test sees `flag[0] == false` → P1 enters]),
      ([8], [`P1` exits: `flag[1] = false`], [false], [false], [0], [both back in their remainder sections]),
    ),
  )

  If steps 3 and 4 were reversed — `P1` writes `turn = 0` first, then `P0` writes `turn = 1` — the last write would be `turn = 1`, so `P1` would enter first and `P0` would wait. *The process whose `turn` write lands last gives way.*
]

=== Why it satisfies the three requirements

+ *Mutual exclusion.* `Pi` enters only if `flag[j] == false` or `turn == i`. If both processes were inside their critical sections, then `flag[0] == flag[1] == true`, and the two `while` conditions could not both have been false: that would require `turn == 0` and `turn == 1` at the same time. Whichever process got in last saw `flag[j] == true` and `turn == i`; while the other stays in its critical section, `flag[j]` stays true and `turn` stays `j`, so the waiting process keeps spinning. Mutual exclusion is preserved.
+ *Progress.* `Pi` can be prevented from entering only while it is stuck in the `while` loop with `flag[j] == true` and `turn == j`. If `Pj` is not ready to enter, `flag[j] == false` and `Pi` enters immediately. If both are ready, `turn` is either `i` (so `Pi` enters) or `j` (so `Pj` enters); once `Pj` exits, it sets `flag[j] = false`, allowing `Pi` to enter. A process in its remainder section cannot block the decision, and the decision is never postponed indefinitely.
+ *Bounded waiting.* When `Pj` exits it sets `flag[j] = false`; if it wants to enter again it must set `flag[j] = true` and then `turn = i`. Because `Pi` does not change `turn` while it is waiting in the `while` loop, `Pi` enters after at most *one* entry by `Pj` — a bound of one.

#keypoint[
  *The restriction — the sentence every answer must include.* Peterson's solution works for *exactly two processes* that alternate between their critical and remainder sections, and it relies on `load` and `store` being *atomic*. The book adds that there are *no guarantees* it works correctly on modern architectures that reorder memory operations — which is why §5.4 introduces hardware atomic instructions.
]

#pitfall[
  *Six slips that cost marks in Peterson questions.* (1) The restriction is "two processes" *and* the atomic load/store assumption — not "two processes" alone. (2) `turn = j` (give way), not `turn = i`. (3) The loop is `while (flag[j] && turn == j)` — `&&`, not `||`; `==` is a comparison. (4) The semicolon after the `while (...)`: the loop has an empty body. (5) `flag[i]` must be cleared in the exit section — forget it and the other process waits forever (progress fails). (6) Bounded waiting is *at most one* entry by `Pj`, not "first come first served".
]

#exam-note[
  *Midterm 2026 Q3 (6 marks)* and *Midterm 2019b Q5* ask the same chain: how does Peterson's solution solve the critical-section problem, how does it preserve the three requirements, and what is its restriction? Write it in this order: (1) restriction — two processes, atomic load/store; (2) the two shared variables; (3) the code for `Pi`; (4) one short paragraph per requirement (mutual exclusion, progress, bounded waiting); (5) the modern-architecture caveat / restriction restated.
]

#source-note[Sources: Silberschatz 9e §5.3 pp. 207–209 (Figure 5.2 and the correctness proof) · Lecture 04 slides 11–12 (deck labels 5.11–5.12) · Midterm 2026 Q3, Midterm 2019b Q5.]

// =============================================================================
== 5.4 Synchronization Hardware

We have just seen one software-based solution, Peterson's solution — and the book warns that software solutions like it are not guaranteed to work on modern architectures. All the solutions in this section are based on the premise of *locking*: protecting critical regions through the use of locks.

On a *single-processor* environment the critical-section problem could be solved simply by preventing interrupts from occurring while a shared variable was being modified: the current sequence of instructions would then execute without preemption, so no unexpected modifications could be made. Nonpreemptive kernels often take this approach. It is *not* feasible on a multiprocessor: disabling interrupts on every processor means sending a message to all processors, which delays entry into each critical section and decreases system efficiency, and it also interferes with a clock kept updated by interrupts.

Modern computer systems therefore provide special *atomic* hardware instructions — atomic means non-interruptible, executed as one uninterruptible unit — that let a processor either *test and modify the content of a word* or *swap the contents of two words* atomically. The textbook abstracts them as `test_and_set()` and `compare_and_swap()`:

#code-block("
boolean test_and_set(boolean *target) {       /* executed ATOMICALLY */
    boolean rv = *target;                     /* remember the old value    */
    *target = true;                           /* set the lock              */
    return rv;                                /* return the old value      */
}

int compare_and_swap(int *value, int expected, int new_value) {
    int temp = *value;                        /* executed ATOMICALLY       */
    if (*value == expected)                   /* write only if it matches  */
        *value = new_value;
    return temp;                              /* ALWAYS returns old value  */
}
", lang: "c")

The important characteristic of `test_and_set()` is that it is executed *atomically*: if two `test_and_set()` instructions are executed simultaneously (each on a different CPU), they are executed sequentially in some arbitrary order. `compare_and_swap()` operates on three operands and is also executed atomically; the operand `value` is set to `new_value` only if `*value == expected`, and regardless of the outcome it always returns the original value of `value`.

=== Simple mutual exclusion with test_and_set() and compare_and_swap()

If the machine supports these instructions, mutual exclusion is easy: declare a global lock and let the first process that finds it free set it and enter. With `test_and_set()` the shared variable is `boolean lock`, initialized to `false`; with `compare_and_swap()` it is a global `int lock`, initialized to `0`:

#code-block("
/* ---------- test_and_set: boolean lock = false; ---------- */
do {
    while (test_and_set(&lock))    /* if lock was already true, returns true */
        ;                          /* do nothing — spin                     */
    /* critical section */
    lock = false;                  /* exit section: free the lock           */
    /* remainder section */
} while (true);

/* ---------- compare_and_swap: int lock = 0; ---------- */
do {
    while (compare_and_swap(&lock, 0, 1) != 0)   /* returns the old lock value */
        ;                                        /* do nothing — spin          */
    /* critical section */
    lock = 0;                      /* exit section: free the lock           */
    /* remainder section */
} while (true);
", lang: "c")

#diagram(caption: [Atomic semantics of `test_and_set()` and `compare_and_swap()`. Two simultaneous calls on different CPUs are serialized in some arbitrary order, so exactly one caller sees the “free” value and enters the critical section while the other spins.])[
  #let phead(t, fill, sc) = block(width: 100%, fill: fill, stroke: 0.8pt + sc, radius: 2pt, inset: (x: 5pt, y: 4pt))[
    #align(center)[#text(font: "DejaVu Sans", size: 7.5pt, weight: "bold", fill: sc)[#t]]
  ]
  #let codebox(s) = block(width: 100%, fill: rgb("#f6f4ef"), stroke: 0.5pt + o-rule, radius: 2pt, inset: (x: 5pt, y: 4pt))[
    #set text(font: "DejaVu Sans Mono", size: 6.1pt)
    #raw(s, block: true)
  ]
  #let lane(body, fill, sc) = block(width: 100%, inset: (x: 5pt, y: 4pt), radius: 2pt, fill: fill, stroke: 0.6pt + sc)[
    #text(size: 7pt)[#body]
  ]
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 8pt,
    row-gutter: 3.5pt,
    phead("(a) test_and_set(&lock)", o-blue-soft, o-blue),
    phead("(b) compare_and_swap(&lock, expected, new_value)", o-warm, o-rust),
    codebox("boolean test_and_set(boolean *target) {
    boolean rv = *target;   /* old value   */
    *target = true;         /* set the lock */
    return rv;
}"),
    codebox("int compare_and_swap(int *value, int expected,
                     int new_value) {
    int temp = *value;
    if (*value == expected)
        *value = new_value;
    return temp;   /* returns OLD value */
}"),
    lane([initial state: `lock = false`], white, o-rule),
    lane([initial state: `lock = 0`], white, o-rule),
    lane([*P0 first:* returns `false`, `lock` becomes `true` → loop exits → *P0 enters the critical section*], o-green-soft, o-green),
    lane([*P0 first:* `lock == 0` matches expected → `lock := 1`, returns `0` → `!= 0` is false → *P0 enters the critical section*], o-green-soft, o-green),
    lane([*P1 second:* returns `true`, `lock` stays `true` → `while (test_and_set(&lock))` keeps spinning], o-warm, o-rust),
    lane([*P1 second:* `lock == 1` ≠ expected → no write, returns `1` → `!= 0` is true → keeps spinning], o-warm, o-rust),
    lane([when P0 exits it sets `lock = false`; the next caller then wins], white, o-rule),
    lane([when P0 exits it sets `lock = 0`; the next caller then wins], white, o-rule),
  )
  #v(4pt)
  #block(width: 100%, inset: (x: 8pt, y: 4pt), radius: 2pt, fill: o-blue-soft, stroke: 0.6pt + o-blue)[
    #align(center)[#text(font: "DejaVu Sans", size: 7.1pt, fill: o-blue)[*Atomic* = the whole read–modify–write executes as one uninterruptible unit; no other instruction can observe a halfway state. An atomic instruction is a non-interruptible instruction.]]
  ]
]

Both simple patterns satisfy *mutual exclusion*, but *neither satisfies bounded waiting*: when a process leaves the critical section it simply sets `lock` free, and the same process can immediately call `test_and_set()` (or `compare_and_swap()`) again and win before any waiting process gets a turn. A waiting process can therefore be overtaken indefinitely. The next algorithm fixes that.

=== Bounded-waiting mutual exclusion with test_and_set()

The shared data structures are `boolean waiting[n];` and `boolean lock;`, all initialized to `false`. Each process has its own local `key`:

#code-block("
/* Shared data (initialized to false): boolean waiting[n]; boolean lock; */
do {
    waiting[i] = true;                    /* entry section: I want in            */
    key = true;
    while (waiting[i] && key)
        key = test_and_set(&lock);        /* key = old value of lock             */
    waiting[i] = false;                   /* got in (or was handed the lock)     */

    /* critical section */

    j = (i + 1) % n;                      /* exit section: scan cyclically       */
    while ((j != i) && !waiting[j])
        j = (j + 1) % n;
    if (j == i)
        lock = false;                     /* nobody waiting: release the lock    */
    else
        waiting[j] = false;               /* hand the critical section to Pj     */

    /* remainder section */
} while (true);
", lang: "c")

+ *Mutual exclusion.* `Pi` can enter only if `waiting[i] == false` or `key == false`. `key` can become false only by executing `test_and_set()`; the first process to do so finds `key == false` and every other process gets `true`. `waiting[i]` can become false only when another process leaves its critical section, and only one `waiting[i]` is set to false at a time.
+ *Progress.* A process exiting the critical section either sets `lock = false` or sets `waiting[j] = false` for some waiting process; both let a waiting process proceed.
+ *Bounded waiting.* On exit, a process scans `waiting` in the cyclic order `i + 1, i + 2, …, n − 1, 0, …, i − 1` and designates the *first* waiting process as the next to enter. Any process waiting to enter therefore does so within `n − 1` turns.

#pitfall[
  *Hardware-instruction traps.*
  - An *atomic* instruction is *non-interruptible* — Midterm 2019b Q2.6 labels as false the claim that an atomic instruction can be interrupted during execution; Midterm 2026 Q1.1 labels as true the statement that it is non-interrupted; Final 2023 T/F labels as false the claim that compare-and-swap could be interruptible.
  - `compare_and_swap()` writes only when `*value == expected`, but it *always returns the original value* of `*value` — that is why the loop tests `!= 0`.
  - Both simple lock patterns (`while (test_and_set(&lock));` and `while (compare_and_swap(&lock, 0, 1) != 0);`) give mutual exclusion but *not* bounded waiting. Bounded waiting needs the `waiting[n]` array and the cyclic scan.
  - The bounded-waiting version does *not* set `lock = false` when a waiting process exists: it hands the entry over by clearing `waiting[j]`, while `lock` stays `true` for the next owner.
]

#exam-note[
  *Where this appears.* Midterm 2019b Q2.6 and Midterm 2026 Q1.1 test the definition of *atomic*; Final 2023 T/F tests that compare-and-swap is not interruptible; Final 2024 Q1.60 asks for the primary disadvantage of busy waiting — it *wastes CPU cycles while waiting for a resource*. Midterm 2019 Q4 / 2021 Q4 deliberately ask for a semaphore implementation *without* busy waiting — the spinning `while (test_and_set(...))` loops above are the reason why: they work, but they burn a processor.
]

#source-note[Sources: Silberschatz 9e §5.4 pp. 209–212 (Figures 5.3–5.7) · Lecture 04 slides 13–18 (deck labels 5.13–5.18) · Midterm 2019b Q2.6, Midterm 2026 Q1.1, Final 2023 T/F, Final 2024 Q1.60.]

// =============================================================================
== 5.5 Mutex Locks

The hardware-based solutions of §5.4 are complicated and generally inaccessible to application programmers. Operating-system designers therefore build *software tools* to solve the critical-section problem. The simplest of these tools is the *mutex lock* — "mutex" is short for *mutual exclusion*. A process must `acquire()` the lock before entering its critical section and `release()` it when it exits the critical section.

#definition(title: "Mutex lock")[
  A mutex lock has a boolean variable `available` whose value indicates whether the lock is available. If the lock is available, a call to `acquire()` succeeds and the lock then becomes unavailable. A process that attempts to acquire an unavailable lock is blocked until the lock is released. `release()` makes the lock available again.
]

Unlike a binary semaphore, an ownership-based *mutex* records who acquired it: only its owner may release it. A binary semaphore tracks permits, not an owner, so a process other than the one that called `wait()` may call `signal()`.

#code-block("
/* Shared: boolean available = true; */
acquire() {
    while (!available)
        ;                 /* busy wait: spin until the lock is free */
    available = false;    /* take the lock (the whole call is atomic) */
}

release() {
    available = true;     /* give the lock back */
}

do {
    acquire();
        /* critical section */
    release();
        /* remainder section */
} while (true);
", lang: "c")

#diagram(caption: [Mutex lock `acquire()` / `release()` state diagram, and the two behaviours available when `acquire()` finds `available == false`: a spinlock waits by looping in place, whereas a blocking lock puts the process to sleep in a wait queue.])[
  #grid(
    columns: (1fr, auto, 1.15fr),
    column-gutter: 5pt,
    align: horizon,
    state-node("Unlocked", sub: "available = true", fill: o-green-soft, sc: o-green),
    harr(label: "acquire() succeeds → available := false"),
    state-node("Locked", sub: "available = false · owner in critical section", fill: o-warm, sc: o-rust),
  )
  #v(2pt)
  #align(center)[#text(font: "DejaVu Sans", size: 6.8pt, fill: o-muted)[↓ another process calls `acquire()` and finds `available == false`]]
  #v(2pt)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 8pt,
    obox("Spinlock path — busy waiting", [stays *runnable* and loops `while (!available) ;` \ no context switch while waiting \ good when the CS is short and/or on a multiprocessor \ *drawback:* burns CPU cycles another process could use], fill: o-blue-soft, sc: o-blue, w: 100%),
    obox("Blocking path — no busy waiting", [placed on the lock's wait queue; state → *waiting* \ the scheduler runs another process \ woken on `release()` and put in the ready queue \ *cost:* context switch to block and to resume], fill: o-green-soft, sc: o-green, w: 100%),
  )
  #v(3pt)
  #block(width: 100%, inset: (x: 8pt, y: 4pt), radius: 2pt, fill: white, stroke: 0.6pt + o-rule)[
    #align(center)[#text(font: "DejaVu Sans", size: 7.1pt)[*release()* sets `available = true` → back to *Unlocked*; a blocked waiter is woken (blocking lock), or the next spin succeeds (spinlock). `acquire()` and `release()` must themselves be atomic — usually built with the hardware instructions of §5.4.]]
  ]
]

Calls to `acquire()` or `release()` must be performed *atomically*; mutex locks are therefore often implemented using the hardware mechanisms of §5.4. The main disadvantage of the implementation above is *busy waiting*: while a process is in its critical section, any other process that tries to enter must loop continuously in `acquire()`. This type of mutex lock is also called a *spinlock* because the process "spins" while waiting for the lock to become available. Continual looping is a problem in a real multiprogramming system, where a single CPU is shared among many processes — busy waiting wastes CPU cycles that some other process might be able to use productively.

Spinlocks do have an advantage, however: *no context switch is required* when a process must wait on a lock, and a context switch may take considerable time. Thus, when locks are expected to be held for *short* times, spinlocks are useful. They are often employed on *multiprocessor* systems, where one thread can spin on one processor while another thread performs its critical section on another processor.

#dtable(
  caption: [Spinlock (busy waiting) versus a blocking mutex lock — the trade-off tested by busy-waiting objective questions.],
  columns: (0.95fr, 1.65fr, 1.65fr),
  header: ([Aspect], [Spinlock — busy waiting in `acquire()`], [Blocking lock — sleep in a wait queue]),
  rows: (
    ([How a waiting process waits], [Loops `while (!available) ;` — stays runnable and burns CPU cycles], [Placed in the lock's wait queue and set to the *waiting* state — removed from the CPU]),
    ([Context switches], [None while waiting — this is its advantage], [At least two: one to block, one to resume after wakeup]),
    ([Best when], [The critical section is held for a very short time, and on multiprocessors where another CPU can run the owner], [The lock may be held for a long time, or a single CPU is shared among many processes]),
    ([Main drawback], [Wastes CPU cycles another process could use productively], [Kernel support and context-switch overhead]),
    ([Examples], [`test_and_set` / `compare_and_swap` spin loops; the mutex code above], [Mutex/semaphore designs that call `block()` and `wakeup()` (blocking lock, §5.6.2)]),
  ),
)

#pitfall[
  *Busy waiting is a trade-off, not a rule.* Midterm 2026 Q1.7 tests the claim that busy waiting is preferable because it avoids context-switch overhead. As a blanket statement this is misleading: spinning avoids a context switch, but it is only sensible when the lock is held for a very short time (and typically on a multiprocessor). Final 2024 Q1.60 makes the standard textbook verdict explicit: the primary disadvantage of busy waiting is that it *wastes CPU cycles while waiting for a resource*. Remember both halves: *advantage = no context switch; disadvantage = wasted cycles*.
]

#exam-note[
  *Final 2025 Q2 \#32 (p. 3)* asks what distinguishes a mutex from a binary semaphore: mutex ownership. A semaphore's binary value does not record which process acquired it. Sources: *OS Final 2025.pdf*, p. 3 · Silberschatz 9e §§5.5–5.6, pp. 212–214 · Lecture 04 slides 19–22.
]

#source-note[Sources: Silberschatz 9e §5.5 pp. 212–213 (Figure 5.8, acquire/release, spinlock discussion) · Lecture 04 slides 19–20 (deck labels 5.19–5.20) · Midterm 2026 Q1.7, Final 2024 Q1.60.]

// =============================================================================
== 5.6 Semaphores

A *semaphore* uses a more robust synchronization tool than a mutex lock: a *semaphore* `S` is an integer variable that, apart from initialization, is accessed only through two standard *atomic* operations: `wait()` and `signal()`. The `wait()` operation was originally termed *P* (from the Dutch *proberen*, "to test"); `signal()` was originally called *V* (from *verhogen*, "to increment"). All modifications to the integer value of the semaphore in `wait()` and `signal()` must be executed *indivisibly*: when one process modifies the semaphore value, no other process can simultaneously modify that same value. In `wait(S)`, both the testing of the value (`S <= 0`) and the possible modification (`S--`) must happen without interruption.

#code-block("
/* Classical definition — suffers from busy waiting (S is never negative) */
wait(S) {
    while (S <= 0)
        ;                /* busy wait */
    S--;
}

signal(S) {
    S++;
}
", lang: "c")

#definition(title: "Counting semaphore vs binary semaphore")[
  *Counting semaphore* — its integer value can range over an unrestricted domain. It is used to control access to a resource consisting of a finite number of instances: the semaphore is initialized to the number of resources available, each process that wants a resource performs `wait()` (decrementing the count), and each process that releases one performs `signal()` (incrementing the count). When the count reaches 0 all resources are in use, and further processes block until the count becomes greater than 0.

  *Binary semaphore* — its integer value can range only between 0 and 1. It behaves similarly to a mutex lock; on systems that do not provide mutex locks, binary semaphores can be used instead for mutual exclusion.
]

Semaphores also synchronize *ordering* between processes. Consider two concurrently running processes `P1` with statement `S1` and `P2` with statement `S2`, and suppose `S2` must execute only after `S1` has completed. Let them share a semaphore `synch`, initialized to 0:

#grid(
  columns: (1fr, 1fr),
  column-gutter: 10pt,
  [
    #block(width: 100%, inset: (x: 8pt, y: 5pt), radius: 2pt, fill: o-blue-soft, stroke: 0.6pt + o-blue)[
      #text(font: "DejaVu Sans", size: 7.1pt, weight: "bold", fill: o-blue)[Process `P1`] \
      #text(font: "DejaVu Sans Mono", size: 7.6pt)[S1; \ signal(synch);]
    ]
  ],
  [
    #block(width: 100%, inset: (x: 8pt, y: 5pt), radius: 2pt, fill: o-warm, stroke: 0.6pt + o-rust)[
      #text(font: "DejaVu Sans", size: 7.1pt, weight: "bold", fill: o-rust)[Process `P2`] \
      #text(font: "DejaVu Sans Mono", size: 7.6pt)[wait(synch); \ S2;]
    ]
  ],
)

Because `synch` is initialized to 0, `P2` will execute `S2` only after `P1` has invoked `signal(synch)`, which is after `S1` has been executed..

=== Semaphore implementation with no busy waiting

To overcome busy waiting, when a process executes `wait()` and finds that the semaphore value is *not positive*, rather than spinning it *blocks itself*: the `block()` operation places the process in a *waiting queue* associated with the semaphore and switches its state to *waiting*; control is transferred to the CPU scheduler, which selects another process to execute. A process blocked on semaphore `S` is restarted when some other process executes `signal()`: the `wakeup()` operation changes the process from the *waiting* state to the *ready* state and places it in the ready queue (whether the CPU switches to it immediately depends on the CPU scheduling algorithm).

Each semaphore has an integer value and a list of processes:

#code-block("
typedef struct {
    int value;
    struct process *list;
} semaphore;

wait(semaphore *S) {
    S->value--;
    if (S->value < 0) {
        add this process to S->list;
        block();                     /* suspend the caller, state -> waiting */
    }
}

signal(semaphore *S) {
    S->value++;
    if (S->value <= 0) {
        remove a process P from S->list;
        wakeup(P);                   /* P: waiting -> ready, into ready queue */
    }
}
", lang: "c")

`block()` suspends the process that invokes it; `wakeup(P)` resumes the execution of a blocked process `P`. Both operations are provided by the operating system as basic *system calls*. In this implementation semaphore values *may be negative* — the opposite of the busy-waiting definition — because the decrement happens *before* the test. If a semaphore value is negative, its magnitude is the number of processes waiting on that semaphore. The list of waiting processes is easily stored as a link field in each PCB; a FIFO queue with head and tail pointers guarantees bounded waiting, although correctness itself does not depend on the queueing strategy.

#diagram(caption: [Semaphore `wait()` / `signal()` flow with a waiting queue. The counter `value` records free resources when positive and blocked processes when negative; `block()` moves the caller to the waiting state, `wakeup(P)` moves a queued process back to the ready queue.])[
  #let opbox(title, body, fill, sc) = block(width: 100%, inset: (x: 5pt, y: 4pt), radius: 2pt, stroke: 0.8pt + sc, fill: fill)[
    #align(center)[#text(font: "DejaVu Sans Mono", size: 7.2pt, weight: "bold", fill: sc)[#title]] \
    #align(center)[#text(font: "DejaVu Sans Mono", size: 6.5pt)[#body]]
  ]
  #let branch(label, body, fill, sc) = block(width: 100%, inset: (x: 4pt, y: 3pt), radius: 2pt, stroke: 0.6pt + sc, fill: fill)[
    #align(left)[#text(font: "DejaVu Sans", size: 6.4pt, weight: "bold", fill: sc)[#label] #text(size: 6.3pt)[#body]]
  ]
  #grid(
    columns: (1fr, 1.18fr, 1fr),
    column-gutter: 6pt,
    row-gutter: 3pt,
    align: horizon,
    opbox("wait(S)", "S.value--;", o-blue-soft, o-blue),
    grid.cell(rowspan: 4, align: center + horizon)[
      #block(width: 100%, inset: (x: 6pt, y: 6pt), radius: 2.5pt, stroke: 1pt + o-ink, fill: white)[
        #align(center)[#text(font: "DejaVu Sans", size: 7.6pt, weight: "bold")[semaphore S]] \
        #v(2pt)
        #block(width: 100%, inset: 4pt, radius: 2pt, fill: o-warm, stroke: 0.6pt + o-rust)[
          #align(center)[#text(font: "DejaVu Sans", size: 6.4pt, fill: o-rust)[integer value]] \
          #align(center)[#text(font: "DejaVu Sans Mono", size: 13pt, weight: "bold", fill: o-rust)[−2]]
        ] \
        #v(2pt)
        #block(width: 100%, inset: 4pt, radius: 2pt, fill: o-blue-soft, stroke: 0.6pt + o-blue)[
          #align(center)[#text(font: "DejaVu Sans", size: 6.4pt, fill: o-blue)[waiting queue S.list (PCB pointers)]] \
          #v(2pt)
          #grid(columns: (1fr, auto, 1fr), column-gutter: 2pt, align: horizon,
            block(width: 100%, inset: 3pt, radius: 1.5pt, fill: white, stroke: 0.6pt + o-blue)[#align(center)[#text(font: "DejaVu Sans Mono", size: 7pt)[P3]]],
            harr(),
            block(width: 100%, inset: 3pt, radius: 1.5pt, fill: white, stroke: 0.6pt + o-blue)[#align(center)[#text(font: "DejaVu Sans Mono", size: 7pt)[P4]]],
          )
          #v(1pt)
          #align(center)[#text(size: 6.2pt, fill: o-muted)[head → P3 → P4 → null (FIFO)]]
        ]
      ]
    ],
    opbox("signal(S)", "S.value++;", o-green-soft, o-green),
    varr(),
    varr(),
    block(width: 100%, inset: 4pt, radius: 2pt, fill: white, stroke: 0.7pt + o-muted)[#align(center)[#text(font: "DejaVu Sans", size: 7pt)[`S.value < 0` ?]]],
    block(width: 100%, inset: 4pt, radius: 2pt, fill: white, stroke: 0.7pt + o-muted)[#align(center)[#text(font: "DejaVu Sans", size: 7pt)[`S.value <= 0` ?]]],
    grid(columns: (1fr, 1fr), column-gutter: 3pt,
      branch("NO", [continue into CS], o-green-soft, o-green),
      branch("YES", [add this process to `S.list`; `block()` → waiting], o-warm, o-rust),
    ),
    grid(columns: (1fr, 1fr), column-gutter: 3pt,
      branch("YES", [remove P from `S.list`; `wakeup(P)` → ready queue], o-warm, o-rust),
      branch("NO", [no waiter: value counts a free resource], o-green-soft, o-green),
    ),
  )
  #v(4pt)
  #grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 6pt,
    block(width: 100%, inset: 4pt, radius: 2pt, fill: o-green-soft, stroke: 0.6pt + o-green)[
      #align(center)[#text(font: "DejaVu Sans Mono", size: 7pt, weight: "bold", fill: o-green)[value > 0]] \
      #align(center)[#text(size: 6.6pt)[*value* resources are free; the next *value* `wait()` calls succeed without blocking]]
    ],
    block(width: 100%, inset: 4pt, radius: 2pt, fill: white, stroke: 0.6pt + o-muted)[
      #align(center)[#text(font: "DejaVu Sans Mono", size: 7pt, weight: "bold", fill: o-muted)[value = 0]] \
      #align(center)[#text(size: 6.6pt)[all resources are in use; nobody is waiting]]
    ],
    block(width: 100%, inset: 4pt, radius: 2pt, fill: o-warm, stroke: 0.6pt + o-rust)[
      #align(center)[#text(font: "DejaVu Sans Mono", size: 7pt, weight: "bold", fill: o-rust)[value < 0]] \
      #align(center)[#text(size: 6.6pt)[the magnitude $|"value"|$ is the number of processes blocked in `S.list`]]
    ],
  )
  #ocap[The picture shows `value = −2`: 0 resources free and 2 processes (P3, P4) blocked. A woken process resumes *inside* `wait()`, after the decrement — it does not decrement again.]
]

=== Worked example: tracing two processes through wait() and signal()

#example(title: "Binary semaphore S = 1 used for mutual exclusion")[
  Two processes share `semaphore S` initialized to `1` with an empty queue. `P1` enters its critical section first; `P2` tries to enter while `P1` is inside. The table shows the exact value of `S` and the queue `S.list` after every call:

  #dtable(
    caption: [Step-by-step trace of `wait(S)` / `signal(S)` for two processes competing for one resource (`S = 1` initially).],
    columns: (0.35fr, 1.3fr, 0.95fr, 0.78fr, 1.6fr),
    header: ([Step], [Action], [value: before → after], [`S.list` after], [Result]),
    rows: (
      ([1], [`P1`: `wait(S)`], [1 → 0], [ ], [0 is not `< 0`: permit granted, *P1 enters the CS*]),
      ([2], [`P2`: `wait(S)`], [0 → −1], [[P2]], [−1 `< 0`: P2 is added to the queue and `block()`ed → *waiting*]),
      ([3], [`P1`: `signal(S)`], [−1 → 0], [ ], [0 `<= 0`: remove P2 and `wakeup(P2)` → P2 moves to the *ready* queue]),
      ([4], [`P2`: resumes, then `signal(S)`], [0 → 1], [ ], [1 is not `<= 0`: nobody to wake; the resource is free again]),
    ),
  )

  Final state: `S = 1`, `S.list` empty — exactly the initial state. *Check the invariant:* at every step, `value` = free resources − blocked processes. Step 2 is the only blocking step: P2 blocks on a value of −1 and is woken when P1's `signal` brings the value back from −1 to 0.
]

=== Deadlocks and starvation

The implementation of a semaphore with a waiting queue may result in a situation where two or more processes are waiting indefinitely for an event that can be caused only by one of the waiting processes — the event in question is the execution of a `signal()` operation. Such processes are said to be *deadlocked*. Consider two processes `P0` and `P1`, each accessing two semaphores `S` and `Q`, both set to the value 1:

#grid(
  columns: (1fr, 1fr),
  column-gutter: 10pt,
  [
    #block(width: 100%, inset: (x: 8pt, y: 5pt), radius: 2pt, fill: o-blue-soft, stroke: 0.6pt + o-blue)[
      #text(font: "DejaVu Sans", size: 7.1pt, weight: "bold", fill: o-blue)[`P0`] \
      #text(font: "DejaVu Sans Mono", size: 7.8pt)[wait(S); \ wait(Q); \ … \ signal(S); \ signal(Q);]
    ]
  ],
  [
    #block(width: 100%, inset: (x: 8pt, y: 5pt), radius: 2pt, fill: o-warm, stroke: 0.6pt + o-rust)[
      #text(font: "DejaVu Sans", size: 7.1pt, weight: "bold", fill: o-rust)[`P1`] \
      #text(font: "DejaVu Sans Mono", size: 7.8pt)[wait(Q); \ wait(S); \ … \ signal(Q); \ signal(S);]
    ]
  ],
)

Suppose `P0` executes `wait(S)` and then `P1` executes `wait(Q)`. When `P0` executes `wait(Q)`, it must wait until `P1` executes `signal(Q)`; similarly, when `P1` executes `wait(S)`, it must wait until `P0` executes `signal(S)`. Neither signal can ever be executed, so `P0` and `P1` are deadlocked.

#definition(title: "Deadlock and starvation")[
  *Deadlock* — a set of processes is in a deadlocked state when every process in the set is waiting for an event that can be caused only by another process in the set. With semaphores this event is usually a `signal()` on a resource another member holds.

  *Starvation (indefinite blocking)* — a process waits indefinitely within the semaphore. Indefinite blocking may occur if processes are removed from the semaphore's list in LIFO (last-in, first-out) order, so a process may never be removed from the queue in which it is suspended.
]

=== Priority inversion

A related scheduling problem arises when a higher-priority process needs to read or modify kernel data currently being accessed by a lower-priority process (or a chain of lower-priority processes). Because kernel data are typically protected with a lock, the higher-priority process has to wait for the lower-priority one to finish. The situation gets worse if the lower-priority process is preempted by another process with a higher priority.

Example from the book: three processes `L`, `M`, `H` with priorities `L < M < H`. `H` needs resource `R`, which is currently held by `L`; when medium-priority `M` becomes runnable it preempts `L`, so `M` delays `H` indirectly. This is *priority inversion*, and it occurs only in systems with more than two priorities. The standard fix is a *priority-inheritance protocol*: a process holding a resource needed by a higher-priority process inherits that higher priority until it releases the resource, then reverts to its own (the book's case study is the Mars Pathfinder rover, 1997).

#pitfall[
  *Semaphore traps.*
  - `wait()` and `signal()` must be *atomic*; implementing them is itself a critical-section problem (inhibit interrupts on a uniprocessor; disable interrupts on every processor or use `compare_and_swap` / spinlocks on SMP).
  - Only the *queue* implementation produces negative values; in the busy-waiting definition `S` is never negative. Here, `−n` means *n processes are blocked*; a wakeup happens only when `signal()` sees `value <= 0` *after* incrementing.
  - A woken process resumes *inside* `wait()` after its earlier `S.value--`; it does not decrement the semaphore a second time.
  - Busy waiting is not completely eliminated: it is moved from the entry section into the short critical sections of `wait()`/`signal()` (~10 instructions). If application critical sections are long (minutes or hours), busy waiting is still extremely inefficient.
  - Incorrect usage (slide 5.38): `signal(mutex)` before the critical section and `wait(mutex)` after it lets several processes into the critical section at once; `wait(mutex)` twice before any `signal(mutex)` deadlocks the caller; omitting a `wait` or `signal` breaks mutual exclusion or leaves processes blocked forever (Final 2023 T/F #27: incorrect use of semaphore operations might lead to deadlock — *true*).
]

#exam-note[
  *The no-busy-waiting semaphore question.* Midterm 2019 Q4 (7 marks) asks for code showing how semaphores solve the critical-section problem *without busy waiting*; Midterm 2021 Q4 asks the same idea and pairs it with readers–writers. The expected code is exactly the `typedef struct { int value; struct process *list; } semaphore;` block plus `wait()` and `signal()` above. Add two sentences of explanation: a process that finds `value < 0` joins `S->list` and calls `block()`, so it leaves the CPU (waiting state) instead of spinning; a `signal()` that brings `value` to `<= 0` removes a process and calls `wakeup(P)`, moving it to the ready queue. Then state the caveat: the only busy waiting left is inside the short `wait()`/`signal()` critical sections.
]

#source-note[Sources: Silberschatz 9e §5.6 pp. 213–218 (classic definition, usage, queue implementation, deadlocks and starvation, priority inversion and the Mars Pathfinder box) · Lecture 04 slides 21–26 and 38 (deck labels 5.21–5.26, 5.38) · Lab 3 — Synchronization (1).pdf, Technical problem 1 (Counter Semaphore) · Midterm 2019 Q4, Midterm 2021 Q4, Final 2023 T/F, Final 2024 Q1.57–Q1.60.]

// =============================================================================
== 5.7 Classic Problems of Synchronization

The three problems in this section are not operating-system features; they are *standard test cases* for synchronization tools. Each has a known semaphore solution, and each is a favourite source of exam questions because the code is short but every line matters.

=== 5.7.1 Bounded-buffer problem

Suppose a *producer* process produces items and inserts them into a buffer that holds at most `n` items, while a *consumer* process removes items and consumes them. The producer must not write into a *full* buffer and the consumer must not remove from an *empty* buffer, and both may not access the buffer entries at the same time — buffer access is a critical section. The solution uses three semaphores:

- `mutex`, initialized to `1` — binary lock protecting access to the buffer and its indices;
- `empty`, initialized to `n` — *counting* semaphore: number of empty slots;
- `full`, initialized to `0` — *counting* semaphore: number of filled slots.

#code-block("\n/* Shared */\nint n;\nsemaphore mutex = 1;      /* protects the buffer, in and out  */\nsemaphore empty = n;      /* counting: empty slots available */\nsemaphore full = 0;       /* counting: filled slots available */\n\n/* Producer */\ndo {\n    /* produce an item in next_produced */\n    wait(empty);          /* wait for a free slot            */\n    wait(mutex);          /* enter the buffer's critical section */\n    /* add next_produced to the buffer */\n    signal(mutex);        /* leave the critical section      */\n    signal(full);         /* one more filled slot            */\n} while (true);\n\n/* Consumer */\ndo {\n    wait(full);           /* wait for a filled slot          */\n    wait(mutex);          /* enter the buffer's critical section */\n    /* remove an item from buffer to next_consumed */\n    signal(mutex);        /* leave the critical section      */\n    signal(empty);        /* one more empty slot             */\n    /* consume the item in next_consumed */\n} while (true);\n", lang: "c")

#diagram(caption: [Bounded-buffer ring buffer with `n = 6`. Slots 0–3 hold items `A`–`D`; `out = 0` points to the next item the consumer will remove, `in = 4` to the next free slot the producer will fill. `empty = 2` and `full = 4` count the free and filled slots, while `mutex = 1` makes the pointer and slot updates a critical section.])[
  #let cx = 128pt
  #let cy = 118pt
  #let rr = 73pt
  #let slots = range(6).map(k => {
    let a = -90deg + k * 60deg
    (cx + rr * calc.cos(a), cy + rr * calc.sin(a))
  })
  #block(width: 100%, height: 232pt, {
    // dashed ring
    place(top + left, dx: cx - 99pt, dy: cy - 99pt,
      circle(radius: 99pt, stroke: (paint: o-rule, thickness: 0.8pt, dash: "dashed"), fill: none))
    // centre information
    place(top + left, dx: cx - 34pt, dy: cy - 29pt,
      box(width: 68pt, height: 58pt, inset: 2pt, radius: 6pt, fill: white, stroke: 0.8pt + o-muted)[
        #align(center + horizon)[
          #text(font: "DejaVu Sans", size: 6.9pt, weight: "bold")[ring, `n = 6`] \
          #text(font: "DejaVu Sans", size: 5.5pt, fill: o-muted)[`full = 4` · `empty = 2`] \
          #text(font: "DejaVu Sans", size: 5.5pt, fill: o-blue)[`out = 0` → item A] \
          #text(font: "DejaVu Sans", size: 5.5pt, fill: o-rust)[`in = 4` → next free]
        ]
      ])
    // six slots
    for k in range(6) {
      let p = slots.at(k)
      let occupied = k <= 3
      let item = ("A", "B", "C", "D", "", "").at(k)
      let lbl = if k == 0 { "A · OUT" } else if k == 4 { "free · IN" } else if occupied { item } else { "free" }
      let bg = if k == 0 { o-blue-soft } else if occupied { o-green-soft } else if k == 4 { o-warm } else { white }
      let bc = if k == 0 { o-blue } else if occupied { o-green } else if k == 4 { o-rust } else { o-rule }
      let tc = if k == 0 { o-blue } else if occupied { o-green } else if k == 4 { o-rust } else { o-muted }
      place(top + left, dx: p.at(0) - 28pt, dy: p.at(1) - 15pt,
        box(width: 56pt, height: 30pt, inset: 1pt, radius: 2pt, fill: bg, stroke: 0.8pt + bc)[
          #align(center + horizon)[
            #text(font: "DejaVu Sans", size: 5.1pt, fill: o-muted)[slot #k] \
            #text(font: "DejaVu Sans", size: if k == 0 or k == 4 { 5.9pt } else { 7pt }, weight: if occupied { "bold" } else { "regular" }, fill: tc)[#lbl]
          ]
        ])
    }
    // right-hand semaphore panel
    place(top + left, dx: 252pt, dy: 0pt, box(width: 222pt, {
      block(width: 100%)[
        #text(font: "DejaVu Sans", size: 7.4pt, weight: "bold", fill: o-ink)[Three semaphores coordinate the ring] \
        #v(2pt)
        #text(font: "DejaVu Sans", size: 6.3pt, fill: o-muted)[Producer writes at `in`; consumer reads at `out`. Both move the pointers while holding `mutex`.] \
        #v(4pt)
      ]
      let scard(name, val, desc, fill, sc) = block(width: 100%, inset: (x: 6pt, y: 4pt), radius: 2pt, fill: fill, stroke: 0.65pt + sc)[
        #grid(columns: (1fr, auto), align: horizon,
          text(font: "DejaVu Sans Mono", size: 6.7pt, weight: "bold", fill: sc)[#name],
          text(font: "DejaVu Sans Mono", size: 7.2pt, weight: "bold", fill: sc)[#val],
        )
        #v(1pt)
        #text(font: "DejaVu Sans", size: 6.2pt)[#desc]
      ]
      scard("semaphore mutex", "= 1", [binary lock: only one process at a time may touch the buffer slots, `in` and `out`.], o-blue-soft, o-blue)
      v(3pt)
      scard("semaphore empty", "= 2", [counting semaphore, initialized to `n = 6`. A producer calls `wait(empty)` before inserting; the current value 2 is the number of free slots.], o-green-soft, o-green)
      v(3pt)
      scard("semaphore full", "= 0 → 4", [counting semaphore, initialized to 0. A consumer calls `wait(full)` before removing; its current value 4 is the number of filled slots.], o-warm, o-rust)
      v(4pt)
      block(width: 100%, inset: (x: 6pt, y: 4pt), radius: 2pt, fill: white, stroke: 0.6pt + o-rule)[
        #align(center)[#text(font: "DejaVu Sans Mono", size: 6.6pt)[`empty + full = n`  →  `2 + 4 = 6`]]
      ]
    }))
  })
  #ocap[Items leave in FIFO order `A, B, C, D`; item A is at `out = 0`. If the producer instead filled all six slots, `empty` would be 0 and the next `wait(empty)` would block the producer until a consumer freed a slot.]
]

#keypoint[
  *Order matters for `wait()`, not for `signal()`.* The producer calls `wait(empty)` *before* `wait(mutex)`, and the consumer calls `wait(full)` *before* `wait(mutex)`. Swap those two waits and the system deadlocks: the producer could hold `mutex` while waiting for an empty slot, and the consumer could never acquire `mutex` to empty one. The three `signal()` calls simply release what this process holds; their relative order is not critical.
]

#pitfall[
  *Symmetry and the single-producer lab version.* Producer waits on `empty` and signals `full`; consumer waits on `full` and signals `empty`. Mixing these up (waiting on `full` as the producer) blocks the producer immediately because `full = 0` initially. Lab 3's Java solution names the semaphores `spaces` (= `empty`) and `elements` (= `full`) and omits `mutex`: that is safe only for *one producer thread and one consumer thread* because `inptr` is updated only by the producer and `outptr` only by the consumer. With several producers or consumers the buffer needs the book's `mutex`.
]

#exam-note[
  *Final 2023 Q2.39* asks which semaphores let a producer and consumer coordinate through a bounded buffer: the counting semaphores *`empty` and `full`* (with the binary `mutex` protecting the buffer itself). For a written answer, write the three declarations, the producer loop, the consumer loop, and the ordering rule above — this is also a ready-made "pseudocode for Chapter 5" question.
]

#exam-note[
  *Final 2025 Q2 \#30–31 (p. 3) and Q7 (p. 7).* The objective items test race conditions and bounded-buffer coordination; the essay asks why `mutex` is still needed with `empty` and `full`: the counts reserve slots/items, while `mutex` protects shared buffer state and indices. Sources: *OS Final 2025.pdf*, pp. 3, 7 · Silberschatz 9e §§5.1, 5.7.1, pp. 203–206, 219–220 · Lecture 04 slides 4–7, 28–30.
]

#source-note[Sources: Silberschatz 9e §5.7.1 pp. 219–220 · Lecture 04 slides 28–30 (deck labels 5.28–5.30) · Lab 3 — Synchronization (1).pdf, Technical problem 2 (Java `spaces` / `elements` producer–consumer) · Final 2023 Q2.39.]

=== 5.7.2 Readers–writers problem

Suppose a database is shared by several concurrent processes. Some processes only *read* the data; others *write* (read and update) it. *Readers* may share the data with other readers, but a *writer* must have exclusive access: while a writer is updating, no other reader or writer may access the data. This is the *readers–writers problem*, and it has variants:

- *First readers–writers problem (readers priority)* — no reader is kept waiting unless a writer has already obtained permission to write. In other words, once a reader is reading, new readers keep entering; a waiting writer may starve.
- *Second readers–writers problem (writers priority)* — once a writer is waiting, new readers are not allowed to enter; the writer writes as soon as possible. A reader may now starve.
- *Reader–writer locks* — the OS API version of the same idea: a lock can be acquired in *read* mode (shared by several readers) or *write* mode (exclusive to one writer). It is useful when readers outnumber writers, but has more overhead than a plain mutex, and only a writer can hold it exclusively.

The shared data structures and the first-variation code are below. Read `writeBlock` as the book's `rw_mutex` — Midterm 2022 uses the names `readCount`, `mutex` and `writeBlock`.

#grid(
  columns: (1fr, 1fr),
  column-gutter: 8pt,
  [
    #block(width: 100%, inset: (x: 8pt, y: 5pt), radius: 2pt, fill: o-blue-soft, stroke: 0.6pt + o-blue)[
      #text(font: "DejaVu Sans Mono", size: 7.2pt)[semaphore rw_mutex = 1;  /* writeBlock */ \
      semaphore mutex = 1; \
      int read_count = 0;  /* readCount  */]
    ]
  ],
  [
    #block(width: 100%, inset: (x: 8pt, y: 5pt), radius: 2pt, fill: o-warm, stroke: 0.6pt + o-rust)[
      #text(font: "DejaVu Sans", size: 6.6pt)[`mutex` guards only `read_count`; `rw_mutex` (`writeBlock`) guards the data set itself. The first reader locks it, the last reader unlocks it. A writer locks and unlocks it on every write.]
    ]
  ],
)

#code-block("\n/* Writer */\ndo {\n    wait(rw_mutex);              /* wait for exclusive access         */\n    /* writing is performed */\n    signal(rw_mutex);            /* release the data set             */\n} while (true);\n\n/* Reader */\ndo {\n    wait(mutex);                 /* protect read_count                */\n    read_count++;                /* register as a reader              */\n    if (read_count == 1)         /* first reader in                  */\n        wait(rw_mutex);          /*   locks out writers              */\n    signal(mutex);               /* allow other readers to register   */\n\n    /* reading is performed */\n\n    wait(mutex);                 /* protect read_count                */\n    read_count--;                /* leave the reader group            */\n    if (read_count == 0)         /* last reader out                  */\n        signal(rw_mutex);        /*   lets a writer in               */\n    signal(mutex);               /* allow other readers to register   */\n} while (true);\n", lang: "c")

The key asymmetry is that a writer always acquires `rw_mutex`, but a reader acquires it *only when it is the first reader* (`read_count` goes from 0 to 1). While any reader is active, `read_count ≥ 1` and `rw_mutex` stays locked, so a writer blocks at its first line; new readers just increment `read_count` under `mutex` and proceed — they *enter freely* even if a writer is already waiting. When the last reader finishes, its `signal(rw_mutex)` releases the data set for the waiting writer. That is why the first variation gives readers priority and can starve writers.

#diagram(caption: [Readers–writers states and transitions for the first variation. `Idle`: `readCount = 0`, `writeBlock = 1`. `Reading`: `readCount = k ≥ 1`, `writeBlock = 0` (held by the first reader); additional readers enter freely. `Writing`: `writeBlock = 0` held by one writer. A writer arriving during `Reading` waits on `writeBlock`; a reader arriving during `Writing` blocks on `writeBlock` *while holding `mutex`*.])[
  #let arrowcell(title, lines, col) = block(width: 100%, fill: white, stroke: 0.55pt + o-rule, radius: 2pt, inset: (x: 3pt, y: 3pt))[
    #align(center)[
      #text(font: "DejaVu Sans", size: 6.2pt, weight: "bold", fill: col)[#title] \
      #for l in lines [#text(font: "DejaVu Sans Mono", size: 5.9pt)[#l] \ ]
      #text(font: "DejaVu Sans", size: 11pt, fill: col)[→]
    ]
  ]
  #grid(
    columns: (1fr, 1.15fr, 1fr),
    column-gutter: 4pt,
    align: horizon,
    state-node("Idle", sub: "readCount = 0 · writeBlock = 1", fill: white, sc: o-muted),
    arrowcell("first reader arrives", ("wait(mutex) ✓", "readCount: 0 → 1", "wait(writeBlock) ✓"), o-blue),
    state-node("Reading", sub: "readCount = k ≥ 1\nwriteBlock = 0", fill: o-blue-soft, sc: o-blue),
  )
  #v(3pt)
  #align(center)[
    #block(inset: (x: 7pt, y: 3pt), radius: 2pt, fill: o-blue-soft, stroke: 0.55pt + o-blue)[
      #text(font: "DejaVu Sans", size: 6.2pt)[*Reading → Idle:* last reader exits: `wait(mutex); readCount--;` `readCount → 0` → `signal(writeBlock)` → `signal(mutex)`]
    ]
  ]
  #v(3pt)
  #grid(
    columns: (1fr, 1.15fr, 1fr),
    column-gutter: 4pt,
    align: horizon,
    state-node("Idle", sub: "readCount = 0 · writeBlock = 1", fill: white, sc: o-muted),
    arrowcell("writer arrives", ("wait(writeBlock) ✓", "only if no reader holds it", "else the writer waits"), o-rust),
    state-node("Writing", sub: "exclusive writer\nreadCount = 0 · writeBlock = 0", fill: o-warm, sc: o-rust),
  )
  #v(5pt)
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 8pt,
    block(width: 100%, inset: (x: 6pt, y: 4pt), radius: 2pt, fill: o-warm, stroke: 0.65pt + o-rust)[
      #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-rust)[Writer arrives during Reading] \
      #text(font: "DejaVu Sans", size: 6.3pt)[Writer blocks on `wait(writeBlock)` (it holds no `mutex`). New readers still do `wait(mutex); readCount++;` and enter freely → *readers priority; the writer can starve*.]
    ],
    block(width: 100%, inset: (x: 6pt, y: 4pt), radius: 2pt, fill: o-blue-soft, stroke: 0.65pt + o-blue)[
      #text(font: "DejaVu Sans", size: 6.8pt, weight: "bold", fill: o-blue)[Reader arrives during Writing] \
      #text(font: "DejaVu Sans", size: 6.3pt)[First reader passes `wait(mutex)`, sets `readCount = 1`, then blocks on `wait(writeBlock)` *holding `mutex`*. Readers 2, 3, … queue on `wait(mutex)`. The writer's `signal(writeBlock)` wakes the first reader.]
    ],
  )
]


#pitfall[
  *Readers–writers traps.*
  - `read_count` is shared, so every increment and decrement — and the `if` test that reads it — must be inside `wait(mutex)`/`signal(mutex)`.
  - A reader does *not* signal `rw_mutex` when it leaves unless it is the *last* reader (`read_count == 0`); signalling on every leave would let a writer in while other readers are still reading.
  - The writer holds `rw_mutex` for the *whole* write, not just the bookkeeping, and never touches `mutex`.
  - Midterm 2022 Q5's scenario: writer inside + 3 readers arrive → reader 1 holds `mutex` and blocks on `writeBlock`; readers 2 and 3 block on `mutex`. So 1 process waits on `writeBlock` and 2 wait on `mutex` (for `n` readers: 1 on `writeBlock`, `n − 1` on `mutex`). When readers are inside and a writer arrives, the writer blocks on `writeBlock` and *new readers can still enter*, so the writer can starve.
]

#exam-note[
  *Midterm 2019 Q4 (7 marks)* and *Midterm 2021 Q4* pair the no-busy-waiting semaphore code with readers–writers. *Midterm 2022 Q5 (6 marks)* gives the code and asks four things: initial values (`readCount = 0`, `mutex = 1`, `writeBlock = 1`); writer updating + 3 readers (reader 1 blocks on `writeBlock` while holding `mutex`, readers 2–3 on `mutex`); writer arriving during reading (waits on `writeBlock`; new readers still enter); and writer starvation (yes — `readCount` never reaches 0). Answer each with the semaphore value and queue state.]

#exam-note[
  *Final 2025 Q1 \#1 (p. 1)* is about §5.7.2: readers may share access, but a writer must be exclusive. The statement that multiple writers may access the resource simultaneously is false. Sources: *OS Final 2025.pdf*, p. 1 · Silberschatz 9e §5.7.2, pp. 220–222 · Lecture 04 slides 31–34.
]

#source-note[Sources: Silberschatz 9e §5.7.2 pp. 220–222 (first and second variations, reader–writer locks) · Lecture 04 slides 31–34 (deck labels 5.31–5.34) · Midterm 2019 Q4, Midterm 2021 Q4, Midterm 2022 Q5 · Final 2024 Q1.59.]

=== 5.7.3 Dining-philosophers problem

Five philosophers sit around a circular table. Each has a bowl of rice and spends its life alternating between *thinking* and *eating*. There are five single chopsticks placed between adjacent philosophers (one on each philosopher's left and one on each philosopher's right); the philosopher needs *both* chopsticks to eat, and can pick up only one at a time. The shared data is `semaphore chopstick[5]`, all initialized to `1`.

#code-block("\n/* Naive solution: shared semaphore chopstick[5], all initialized to 1 */\ndo {\n    wait(chopstick[i]);                  /* pick up left fork   */\n    wait(chopstick[(i + 1) % 5]);        /* pick up right fork  */\n\n    /* eat */\n\n    signal(chopstick[i]);                /* put down left fork  */\n    signal(chopstick[(i + 1) % 5]);      /* put down right fork */\n\n    /* think */\n} while (true);\n", lang: "c")

This naive solution guarantees that *no two neighbors eat at the same time*, but it is deadlock-prone and therefore not an acceptable solution: if all five philosophers pick up their left chopstick at the same time, every `chopstick[i]` is 0, and each philosopher blocks forever waiting for the right chopstick held by the next philosopher.

#diagram(caption: [Dining philosophers: `P0`–`P4` sit around the circular table with forks `F0`–`F4` between them. Each `Pi` has picked up its left fork `Fi` and is blocked waiting for its right fork `F(i+1) mod 5` (dashed arrows). All five forks are held, so every philosopher waits in a cycle — deadlock.])[
  #let cx = 244pt
  #let cy = 162pt
  #let rp = 128pt
  #let rf = 133pt
  #let phis = range(5).map(k => {
    let a = -90deg + k * 72deg
    (cx + rp * calc.cos(a), cy + rp * calc.sin(a))
  })
  #let forks = range(5).map(k => {
    let a = -90deg + k * 72deg + 36deg
    (cx + rf * calc.cos(a), cy + rf * calc.sin(a))
  })
  #block(width: 100%, height: 314pt, {
    // round table rim
    place(top + left, dx: cx - 136pt, dy: cy - 136pt,
      circle(radius: 136pt, stroke: (paint: o-rule, thickness: 0.8pt, dash: "dashed"), fill: none))
    // wait arrows: first so boxes cover their tails
    for k in range(5) {
      let p = phis.at(k)
      let f = forks.at(calc.rem(k + 1, 5))
      let dx = (f.at(0) - p.at(0)) / 1pt
      let dy = (f.at(1) - p.at(1)) / 1pt
      let len = calc.sqrt(dx * dx + dy * dy)
      let ux = dx / len
      let uy = dy / len
      let back = calc.min(25 / calc.abs(ux), 10 / calc.abs(uy)) + 2
      seg-arrow(p.at(0), p.at(1), f.at(0) - ux * back * 1pt, f.at(1) - uy * back * 1pt,
        col: o-rust, w: 0.95pt, dash: "dashed", head: 5.5pt)
    }
    // forks (all held)
    for k in range(5) {
      let f = forks.at(k)
      place(top + left, dx: f.at(0) - 25pt, dy: f.at(1) - 10pt,
        box(width: 50pt, height: 20pt, inset: 0pt, radius: 2pt, fill: o-warm, stroke: 0.8pt + o-rust)[
          #align(center + horizon)[
            #text(font: "DejaVu Sans Mono", size: 6.5pt, weight: "bold", fill: o-rust)[F#k] \
            #text(font: "DejaVu Sans", size: 5.0pt)[held by P#k]
          ]
        ])
    }
    // philosophers
    for k in range(5) {
      let p = phis.at(k)
      place(top + left, dx: p.at(0) - 46pt, dy: p.at(1) - 16pt,
        box(width: 92pt, height: 32pt, inset: 1pt, radius: 3pt, fill: o-blue-soft, stroke: 0.8pt + o-blue)[
          #align(center + horizon)[
            #text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: o-blue)[P#k] \
            #text(font: "DejaVu Sans", size: 5.9pt)[took F#k · waits F#calc.rem(k + 1, 5)]
          ]
        ])
    }
    // centre badge
    place(top + left, dx: cx - 61pt, dy: cy - 31pt,
      box(width: 122pt, height: 62pt, inset: (x: 4pt, y: 3pt), radius: 5pt, fill: white, stroke: 0.9pt + o-rust)[
        #align(center + horizon)[
          #text(font: "DejaVu Sans", size: 6.9pt, weight: "bold", fill: o-rust)[DEADLOCK CYCLE] \
          #text(font: "DejaVu Sans", size: 5.9pt)[all 5 hold left fork `F_i`] \
          #text(font: "DejaVu Sans", size: 5.9pt)[and wait for right fork `F_(i+1)`] \
          #text(font: "DejaVu Sans", size: 5.9pt, fill: o-muted)[`chopstick[0..4] = 0` · nobody eats]
        ]
      ])
  })
  #ocap[The dashed arrows are not extra forks: they show *which fork each philosopher is waiting for*. Because every arrow points to a fork already held by the next philosopher, the wait-for graph is a directed cycle with no exit.]
]

Three standard ways to remove the deadlock:

+ *Allow at most four philosophers at the table at the same time.* With only four active, at least one can pick up both chopsticks and finish, breaking the cycle. This needs an extra counting semaphore (e.g. `room = 4`: `wait(room)` before picking up, `signal(room)` after eating).
+ *Pick up both chopsticks only if both are available.* The philosopher checks and grabs both inside one critical section (for example using a `mutex` plus a local `boolean` array of availability), so no one holds one chopstick while waiting for another.
+ *Asymmetric acquisition order (odd/even).* Odd-numbered philosophers pick up their left chopstick first and then their right; even-numbered philosophers pick up their right chopstick first and then their left. One code block showing the fix:

#code-block("\n/* Deadlock-free fix: break the circular wait by reversing the order for odd i */\ndo {\n    if (i % 2 == 0) {                    /* even: left then right */\n        wait(chopstick[i]);              /* left fork  */\n        wait(chopstick[(i + 1) % 5]);    /* right fork */\n    } else {                             /* odd: right then left  */\n        wait(chopstick[(i + 1) % 5]);    /* right fork */\n        wait(chopstick[i]);              /* left fork  */\n    }\n\n    /* eat */\n\n    signal(chopstick[i]);\n    signal(chopstick[(i + 1) % 5]);\n\n    /* think */\n} while (true);\n", lang: "c")

#keypoint[
  *Deadlock-free is not the same as starvation-free.* The odd/even ordering (and the other two fixes) removes the circular-wait deadlock, but a philosopher may still wait indefinitely if neighbours repeatedly grab the forks first. The dining-philosophers problem is a *correctness test* for synchronization: a solution must rule out deadlock *and* starvation, and every philosopher must release both forks even if an exception occurs in a real implementation.
]

#pitfall[
  *Dining-philosophers traps.* (1) The naive loop is not "wrong" because two neighbours eat together — it actually guarantees no two neighbours eat at once. It is wrong because it can *deadlock*. (2) `chopstick[i]` is `Pi`'s left fork and `chopstick[(i+1)%5]` is its right fork in this text and in the lecture; some books reverse the naming, so state your convention. (3) Every `wait` needs a matching `signal` on the *same* chopstick. (4) "Allow at most four" needs a fifth counting semaphore; "pick up both or none" needs a critical section around the test; both are valid fixes, as is odd/even ordering.
]

#source-note[Sources: Silberschatz 9e §5.7.3 pp. 222–223 (Figure 5.13 and the three remedies) · Lecture 04 slides 35–37 (deck labels 5.35–5.37).]

// =============================================================================
== Exam focus

The Chapter 5 syllabus explicitly lists *pseudocode* among the question types (with complete, MCQ and problem questions), and objective items carry 15–20 marks. Everything written in this chapter can be answered from *six templates*. Reproduce the template first, then explain it line by line in one or two sentences. If the paper renames variables (`writeBlock` for `rw_mutex`, `readCount` for `read_count`), keep the paper's names.

#text(font: "DejaVu Sans", size: 7.6pt, fill: o-muted)[*Table — Six exam-ready pseudocode templates.* If a question says “write pseudocode for Chapter 5”, these cover every algorithmic topic in sections 5.3–5.7.]

#data-table(
  columns: (1.0fr, 2.35fr, 1.3fr),
  header: ([Problem], [Template to write from memory], [Must-not-forget]),
  rows: (
    ([*Peterson* §5.3], [`flag[i] = true; turn = j;` \ `while (flag[j] && turn == j);` \ critical section \ `flag[i] = false;`], [Exactly *two* processes; atomic loads/stores; bound = 1 entry by `Pj`; `&&` not `||`]),
    ([*`test_and_set`* bounded waiting §5.4], [`waiting[i] = true; key = true;` \ `while (waiting[i] && key) key = test_and_set(&lock);` \ `waiting[i] = false;` critical section \ scan `j = (i+1) % n` for first `waiting[j]`; clear `waiting[j]`, else `lock = false`], [The scan is cyclic; bound = `n − 1` turns; hand-off leaves `lock = true`]),
    ([*Semaphore without busy waiting* §5.6.2], [`typedef struct { int value; struct process *list; } semaphore;` \ `wait`: `S->value--; if (S->value < 0) { add to S->list; block(); }` \ `signal`: `S->value++; if (S->value <= 0) { remove P; wakeup(P); }`], [`< 0` blocks; `<= 0` wakes; negative magnitude = number waiting; only short internal busy wait remains]),
    ([*Bounded buffer* §5.7.1], [`mutex = 1; empty = n; full = 0;` \ producer: `wait(empty); wait(mutex); insert; signal(mutex); signal(full);` \ consumer: `wait(full); wait(mutex); remove; signal(mutex); signal(empty);`], [Wait on `empty`/`full` *before* `mutex`; reverse signals; count `empty` and `full` are counting semaphores]),
    ([*Readers–writers* §5.7.2], [writer: `wait(rw_mutex); write; signal(rw_mutex);` \ reader: `wait(mutex); read_count++; if (read_count == 1) wait(rw_mutex); signal(mutex);` \ read; `wait(mutex); read_count--; if (read_count == 0) signal(rw_mutex); signal(mutex);`], [`rw_mutex` = `writeBlock`; first reader locks, last reader unlocks; first variation lets new readers in → writer starvation]),
    ([*Dining philosophers* §5.7.3], [`wait(chopstick[i]); wait(chopstick[(i+1)%5]);` \ eat; signal both forks; think \ fix: odd `i` takes `(i+1)%5` then `i`; even takes `i` then `(i+1)%5`], [Naive is deadlock-prone (all take left); fixes: room = 4, grab both-or-none, odd/even order; deadlock-free $\neq$ starvation-free]),
  ),
)

=== What past papers asked

- *Peterson explain/prove — Midterm 2026 Q3 (6 marks), Midterm 2019b Q5.* State the restriction, the shared variables, the code, then one paragraph each for mutual exclusion, progress and bounded waiting. Midterm 2019b Q7 separately asks for the three critical-section requirements (one mark each); Midterm 2026 Q3 combines both. Midterm 2019 Q1.10 (that meeting only one requirement is enough) is *false* — all three are required; Final 2024 Q1.48's odd-one-out is *priority inversion*, not a requirement.
- *Semaphores without busy waiting + readers–writers — Midterm 2019 Q4 (7 marks), Midterm 2021 Q4.* Write the `typedef struct` and both functions, state that `block()` puts the caller in the waiting state and `wakeup()` moves it to the ready queue, then give the shared declarations, writer code and reader code. The only busy waiting left is inside the short `wait()`/`signal()` sections.
- *Readers–writers trace — Midterm 2022 Q5 (6 marks).* Initial values: `readCount = 0`, `mutex = 1`, `writeBlock = 1`. Writer updating + 3 readers: reader 1 holds `mutex` and blocks on `writeBlock`; readers 2 and 3 block on `mutex` (1 on `writeBlock`, 2 on `mutex`). Readers reading + writer arrives: writer blocks on `writeBlock`; new readers may still enter. Writers can starve because `readCount` never reaches 0. Final 2024 Q1.59 tests the same first variation.
- *Objective definitions and consequences.* Race condition (Final 2024 Q1.38), data inconsistency (Midterm 2021 Q1.12), atomic = non-interruptible (Midterm 2026 Q1.1; Midterm 2019b Q2.6; Final 2023 T/F on compare-and-swap), entry section requests permission (Final 2023 T/F), incorrect `signal`/`wait` order lets several processes into the CS (Final 2024 Q1.57) or deadlocks (Q1.58), busy waiting wastes CPU cycles (Q1.60), incorrect semaphore use can deadlock (Final 2023 T/F), and `empty`/`full` are the bounded-buffer counting semaphores (Final 2023 Q2.39).
- *Final 2025 map (120-minute duration assumed).* Q1 \#1 (p. 1): readers–writers; Q1 \#20 and Q6 (pp. 1, 7): critical-section definition and all three requirements; Q2 \#30–32 (p. 3): race condition, bounded-buffer synchronization and mutex ownership; Q7 (p. 7): why the buffer mutex complements `empty`/`full`. Sources: *OS Final 2025.pdf*, pp. 1, 3, 7 · Silberschatz 9e §§5.1–5.2, 5.5–5.7.1, pp. 203–207, 212–220 · Lecture 04 slides 4–10, 19–22, 28–34.
- *Trap wording to slow down for.* Busy waiting avoids the cost of a context switch, but that does *not* make it the better choice in general (Midterm 2026 Q1.7): it is acceptable only for short critical sections / multiprocessor spinning, and its disadvantage is wasted CPU cycles. A solution must satisfy *all* requirements, not one. A semaphore implementation with a queue allows negative values; the busy-waiting version never does.

#keypoint[
  *Answer skeleton for any synchronization question.* (1) Define the problem and identify the shared data and critical section. (2) List the shared variables/semaphores with their initial values. (3) Write the code template with wait/acquire before the critical section and signal/release after it. (4) For a trace, draw a small table: step, action, value before → after, wait-queue after, resulting state. (5) Check the three requirements (mutual exclusion, progress, bounded waiting), then mention deadlock and starvation. Initial values worth recalling: `mutex = 1`, `empty = n`, `full = 0`; `rw_mutex` (`writeBlock`) `= 1`, `read_count = 0`; all `chopstick[5] = 1`. This five-step structure earns method marks even if a variable name slips.
]

#source-note[Sources: Operating Systems course syllabus, Chapter 5 (question types and marks) · Midterm 2019 Q1.10, Q4 · Midterm 2019b Q2.6, Q5, Q7 · Midterm 2021 Q1.12, Q4 · Midterm 2022 Q5 · Midterm 2026 Q1.1, Q1.7, Q3 · Final 2023 T/F items and Q2.39 · Final 2024 Q1.38, Q1.48, Q1.57–Q1.60.]
