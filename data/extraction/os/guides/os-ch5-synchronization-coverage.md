# Chapter 5 — Process Synchronization: coverage notes

Companion to `data/study-guides/os/pdfs/os-ch5-synchronization.pdf` (22 A4 pages at last compile; source `scripts/study-guide-generation/typst/os/os-ch5-synchronization.typ`, 1132 lines). Guide ID: `os-ch5-synchronization`.

Heading order: `== 5.1 Background` → `== 5.2 The Critical-Section Problem` → `== 5.3 Peterson's Solution` → `== 5.4 Synchronization Hardware` → `== 5.5 Mutex Locks` → `== 5.6 Semaphores` → `== 5.7 Classic Problems of Synchronization` → `== Exam focus`.

Sources used: Silberschatz *Operating System Concepts* 9e §5.1–5.7 (printed pp. 203–223; extracted text `C:/Users/LOQ/AppData/Local/Temp/opencode/os_work/src/book.txt`), Lecture 04 — Chapter 5 slides (deck labels 5.4–5.38; `.../src/lectures/Chapter 5 - Process Synchronization (1).txt`), Lab 3 — Synchronization (`.../src/labs/Lab 3 - Synchronization (1).txt`), and the OS past-exam transcriptions (`data/extraction/os/exam-transcriptions.md`; Midterm 2019, 2019b, 2021, 2022, 2026; Final 2023, 2024). Template: `scripts/study-guide-generation/typst/lib/os.typ` (`os-guide-doc`, palette) plus `lib/guide.typ` and local helpers (`definition`, `keypoint`, `example`, `exam-note`, `pitfall`, `source-note`, `diagram`, `data-table`, `code-block`, `obox`, `opill`, `harr`, `varr`, `state-node`).

## Section-by-section coverage

### 5.1 Background
- Cooperating processes and the bounded-buffer counter example: producer runs `counter++`, consumer runs `counter--` on shared `counter`; each high-level statement is three machine steps through a private register (`register1`/`register2`), so the two can interleave.
- Race-condition definition: several processes access and manipulate the same data concurrently and the outcome depends on the order of access; synchronization is required.
- **Figure 1**: race-condition interleaving timeline T0–T5 starting from `counter = 5` — producer loads 5, increments to 6, stores 6; consumer loads 5, decrements to 4, stores 4 last, losing the producer's update (expected 5).
- **Table 1** / worked example: enumeration of all $\binom{6}{3} = 20$ interleavings of the six machine steps — final value 4 in 9 orders, 5 in 2 orders, 6 in 9 orders; only 2/20 (10%) correct; the `counter = 1` variant from Lab 3 gives 0 / 1 / 2 with the same 9 / 2 / 9 split. Table lists example orders `PPPCCC`, `PPCCPC`, `PPCCCP`.
- Keypoint: the code is not "wrong" — the bug is the absence of mutual exclusion, and one C statement expands to three machine steps. Pitfall: race condition ≠ deadlock; both lost-update outcomes (4 and 6) are wrong, not only the slide's T0–T5 trace.
- Source note §5.1, pp. 203–206; Lecture 04 labels 5.4–5.7; Lab 3 Theoretical §1–2; Midterm 2021 Q1.12, Final 2024 Q1.38.

### 5.2 The Critical-Section Problem
- Critical section, entry section, exit section and remainder section; the critical-section problem is the protocol that lets processes cooperate while guaranteeing that no two execute in their critical sections at once.
- **Figure 2**: general structure of process `Pi` (after textbook Figure 5.1) — entry section → critical section → exit section → remainder section, repeating in a `do … while (true)` loop; only the critical section is protected by the entry/exit protocol.
- **Table 2**: the three requirements with book wording, lecture wording and a "violation looks like" column — mutual exclusion; progress (selection cannot be postponed indefinitely; only processes not in their remainder sections participate); bounded waiting (a bound on how many other processes may enter after a request). Keypoint gives the slides' shortened progress wording and the two assumptions: every process executes at nonzero speed, and no assumption is made about relative speeds.
- Pitfall: all three requirements must hold — Midterm 2019 Q1.10 ("at least one") is false; Final 2024 Q1.48's odd-one-out is *priority inversion*, not a requirement.
- Race conditions inside the kernel: open-file list example; nonpreemptive kernels (no preemption in kernel mode, essentially race-free) versus preemptive kernels (more responsive and real-time friendly, but shared kernel data need protection, especially on SMP).
- Source note §5.2, pp. 206–207; Lecture 04 labels 5.8–5.10; Lab 3 Theoretical §1; Midterm 2019 Q1.10, Midterm 2019b Q7, Midterm 2026 Q3, Final 2023 T/F, Final 2024 Q1.48.

### 5.3 Peterson's Solution
- Full C-like code for process `Pi` (`j = 1 − i`): shared `flag[2]` and `turn`; entry sets `flag[i] = true; turn = j;` and spins on `while (flag[j] && turn == j) ;`; exit clears `flag[i] = false`; remainder loop.
- **Figure 3**: two symmetric flows for `P0` (`j = 1`) and `P1` (`j = 0`) — set flag, give `turn` to the other, test wait condition, critical section, clear flag, remainder; only the process that passes the test enters while the other spins.
- **Table 3** / worked example: simultaneous-entry trace — both set flags; `P0` writes `turn = 1`, `P1` writes `turn = 0`; `P0` sees `flag[1] && turn == 1` false and enters, `P1` spins on `flag[0] && turn == 0`; when `P0` clears `flag[0]`, `P1` enters. Shows the "last writer of `turn` gives way" rule and the one-entry bound.
- Prose proof of mutual exclusion (both inside would require `turn == 1` and `turn == 0`), progress (`flag[j]` false or `turn` favours `i`), and bounded waiting (at most one entry by `Pj` after `Pi` sets `flag[i]`, because `Pj` must clear `flag[j]` for `Pi` to pass and `Pi`'s setting of `turn = j` blocks re-entry).
- Keypoint: the restriction sentence — exactly two processes; relies on atomic `load`/`store`; no guarantee on modern architectures that reorder memory operations (motivates §5.4 hardware instructions). Pitfall: six slips — restriction is two processes *and* atomic load/store; `turn = j`; `&&` not `||`; semicolon after `while`; clear `flag[i]`; bound is at most one entry, not FCFS.
- Exam note: Midterm 2026 Q3 (6 marks) and Midterm 2019b Q5 answer chain — restriction, shared variables, code, one paragraph per requirement, modern-architecture caveat.
- Source note §5.3, pp. 207–209; Lecture 04 labels 5.11–5.12; Midterm 2026 Q3, Midterm 2019b Q5.

### 5.4 Synchronization Hardware
- Locking premise; single-processor solution by disabling interrupts works on one core but is not feasible on multiprocessors (message costs, delayed interrupts, clock skew).
- C-like definitions and atomic semantics of `test_and_set()` (returns old `*target`, sets `*target = true`) and `compare_and_swap(int *value, expected, new_value)` (writes `new_value` only if `*value == expected`, always returns the old value); atomic means non-interruptible/indivisible.
- Simple mutual-exclusion loops using `boolean lock = false` with `while (test_and_set(&lock) && / ;)` and `int lock = 0` with `while (compare_and_swap(&lock, 0, 1) != 0) ;`, followed by `lock = false` / `0` in the exit section.
- **Figure 4**: atomic semantics side by side for both instructions — two simultaneous calls from different CPUs serialize in some order; `P0` sees the free value and enters, `P1` sees the held value and spins; exit frees the lock for the next caller.
- Prose: both simple patterns give mutual exclusion but *not* bounded waiting, because an exiting process can immediately win again. Bounded-waiting algorithm with `boolean waiting[n]`, `boolean lock` (both false) and local `key`: set `waiting[i] = true; key = true;`, spin `while (waiting[i] && key) key = test_and_set(&lock);`, clear `waiting[i]`; exit scans `j = (i + 1) % n` cyclically for the first `waiting[j]`, then either sets `lock = false` (no one waiting) or `waiting[j] = false` (hand-off).
- Numbered proof: mutual exclusion, progress, bounded waiting (first waiting process in cyclic order enters within `n − 1` turns; hand-off keeps `lock = true`).
- Pitfalls: atomic = non-interruptible (Midterm 2019b Q2.6 false; Midterm 2026 Q1.1 true; Final 2023 T/F compare-and-swap not interruptible); `compare_and_swap` always returns the original value; simple loops lack bounded waiting; hand-off leaves `lock = true`.
- Exam note: where atomicity and busy-waiting objective questions appear (Midterm 2019b Q2.6, Midterm 2026 Q1.1, Final 2023 T/F, Final 2024 Q1.60, Midterm 2019 Q4 / 2021 Q4 link to §5.6).
- Source note §5.4, pp. 209–212; Lecture 04 labels 5.13–5.18; Midterm 2019b Q2.6, Midterm 2026 Q1.1, Final 2023 T/F, Final 2024 Q1.60.

### 5.5 Mutex Locks
- Mutex-lock definition: simplest software tool for mutual exclusion; a process must `acquire()` the lock before entering and `release()` it afterwards; `acquire()`/`release()` must be atomic and are built with the §5.4 hardware mechanisms.
- Code: shared `boolean available = true;`, `acquire()` spins `while (!available) ;` then sets `available = false`, `release()` sets `available = true`, used around the critical section in a `do … while (true)` loop.
- **Figure 5**: state diagram `Unlocked (available = true)` → `acquire() succeeds → available := false` → `Locked (available = false · owner in critical section)`, plus the branch when a second process calls `acquire()` and finds `available == false`: spinlock path (stays runnable, loops, no context switch, good for short critical sections/multiprocessors, burns CPU cycles) versus blocking path (wait queue, state → waiting, woken on `release()`, context-switch cost).
- **Table 4**: spinlock versus blocking mutex — how a waiting process waits, context switches, best when, main drawback, examples.
- Prose: busy waiting wastes CPU cycles on a single shared CPU; spinlocks are useful when locks are short and on multiprocessors because no context switch is required.
- Pitfall: busy waiting is a trade-off — Midterm 2026 Q1.7 ("more desirable to avoid context switch overhead") is misleading as a blanket statement; Final 2024 Q1.60's textbook verdict is that it wastes CPU cycles while waiting; remember advantage = no context switch, disadvantage = wasted cycles.
- Source note §5.5, pp. 212–213; Lecture 04 labels 5.19–5.20; Midterm 2026 Q1.7, Final 2024 Q1.60.

### 5.6 Semaphores
- Semaphore definition (Dijkstra; `wait()`/`signal()` originally P/V from Dutch *proberen*/*verhogen*), operations must be atomic/indivisible; **Definition box**: counting semaphore (range over an unrestricted domain; controls access to a finite number of resources) versus binary semaphore (0/1; also called mutex lock); usage ordering — `wait` before critical section, `signal` after; order of `wait` calls matters, order of `signal` calls does not.
- Classical implementation code: `wait(S) { while (S <= 0) ; S--; }` and `signal(S) { S++; }` — busy waiting in the entry section; semaphore value is never negative in this version.
- **Figure 6**: queue implementation flow for `wait(S)` and `signal(S)` around semaphore state showing `value = −2` and waiting queue `P3 → P4` (head → P3 → P4 → null, FIFO): `wait` decrements then tests `value < 0` → add to list and `block()` (yes: wait; no: continue into CS); `signal` increments then tests `value <= 0` → remove a process P and `wakeup(P)` (yes: wake up; no: no waiter). Legend for `value > 0` (free resources), `value = 0` (all resources in use, no waiters), `value < 0` (magnitude = blocked processes). Caption notes `block()` moves the caller to waiting, `wakeup(P)` moves a queued process to the ready queue.
- Queue implementation code (no busy waiting): `typedef struct { int value; struct process *list; } semaphore;`; `wait(semaphore *S)` does `S->value--`, and if `< 0` adds the process to `S->list` and calls `block()`; `signal(semaphore *S)` does `S->value++`, and if `<= 0` removes a process P from `S->list` and calls `wakeup(P)`. Prose: values may be negative; magnitude = number of waiting processes; PCB link field; FIFO head/tail pointers give bounded waiting; only busy waiting left is inside the short `wait`/`signal` critical sections.
- **Table 5** / worked example: two processes P1, P2 competing for one resource (`S = 1`, empty queue): P1 `wait` 1 → 0 enters CS; P2 `wait` 0 → −1, queued and blocked; P1 `signal` −1 → 0, dequeues and wakes P2; P2 resumes inside `wait` (no second decrement), then `signal` 0 → 1; ends at initial state; invariant `value` = free resources − blocked processes.
- Deadlocks and starvation: two semaphores `S` and `Q` both 1, `P0` does `wait(S); wait(Q);` and `P1` does `wait(Q); wait(S);` → deadlock; **Definition box**: deadlock versus starvation (indefinite blocking, e.g. LIFO removal from the semaphore list).
- Priority inversion: `L < M < H` example where `H` needs a resource held by `L`, `M` preempts `L` and indirectly delays `H`; priority-inheritance protocol (holder inherits higher priority until release); occurs only with more than two priorities; Mars Pathfinder mentioned in source note.
- Pitfall: semaphore traps — `wait`/`signal` must be atomic; only queue implementation gives negative values; woken process resumes inside `wait` after its decrement; busy waiting moved to short internal sections; incorrect usage (signal before CS, double wait, missing wait/signal) breaks mutual exclusion or deadlocks (Final 2023 T/F true).
- Exam note: no-busy-waiting semaphore question — Midterm 2019 Q4 (7 marks), Midterm 2021 Q4 — expected `typedef struct` + both functions + block/wakeup explanation + "only short internal busy waiting remains".
- Source note §5.6, pp. 213–218; Lecture 04 labels 5.21–5.26 and 5.38; Lab 3 Technical problem 1 (Counter Semaphore); Midterm 2019 Q4, Midterm 2021 Q4, Final 2023 T/F, Final 2024 Q1.57–Q1.60.

### 5.7 Classic Problems of Synchronization
- Opening paragraph frames the three problems as standard test cases for synchronization tools; each subsection ends with its own source note.
- **Figure 7**, **Figure 8**, **Figure 9** cover the three problems (see diagrams list below).

### 5.7.1 Bounded-buffer problem
- Shared declarations and full producer/consumer code: `int n; semaphore mutex = 1; semaphore empty = n; semaphore full = 0;` producer does `wait(empty); wait(mutex); add item; signal(mutex); signal(full);`; consumer does `wait(full); wait(mutex); remove item; signal(mutex); signal(empty);` then consumes.
- **Figure 7**: ring buffer with `n = 6` slots — slots 0–3 hold items A–D; `out = 0` points at the next item to remove, `in = 4` at the next free slot; center state `out = 0`, `in = 4`, `full = 4`, `empty = 2`; right-hand cards show `mutex = 1` protects pointer/slot updates (`in`, `out`), `empty = 2` counts free slots, `full = 4` counts filled slots.
- Keypoint: order matters for `wait()` — `wait(empty)`/`wait(full)` before `wait(mutex)`, otherwise deadlock (producer holds `mutex` waiting for empty slot the consumer can never free); `signal()` order is not critical.
- Pitfall: symmetry (producer waits `empty`/signals `full`; consumer waits `full`/signals `empty`; waiting on `full` first blocks producer immediately since `full = 0`); Lab 3 Java version names semaphores `spaces` (= `empty`) and `elements` (= `full`) and omits `mutex` — safe only for one producer and one consumer because `inptr` is producer-only and `outptr` is consumer-only; multiple producers/consumers need the book's `mutex`.
- Exam note: Final 2023 Q2.39 — `empty` and `full` are the counting semaphores, `mutex` the binary one; ready-made "pseudocode for Chapter 5" answer.
- Source note §5.7.1, pp. 219–220; Lecture 04 labels 5.28–5.30; Lab 3 Technical problem 2; Final 2023 Q2.39.

### 5.7.2 Readers–writers problem
- Problem statement: data set shared by readers (read only) and writers (read and write); multiple readers may read concurrently, a writer needs exclusive access; first readers–writers problem (readers priority — no reader kept waiting unless a writer already has permission; writers may starve) versus second readers–writers problem (writers priority — once a writer is waiting, new readers are blocked; readers may starve); reader–writer locks (read mode shared, write mode exclusive) as the OS API version.
- Shared data and code: `semaphore rw_mutex = 1; semaphore mutex = 1; int read_count = 0;` note that the book's `rw_mutex` is Midterm 2022's `writeBlock`; writer does `wait(rw_mutex); write; signal(rw_mutex);`; reader does `wait(mutex); read_count++; if (read_count == 1) wait(rw_mutex); signal(mutex);` read; `wait(mutex); read_count--; if (read_count == 0) signal(rw_mutex); signal(mutex);`. Callout boxes explain that `mutex` guards only `read_count` (and is held across the `wait(rw_mutex)` for the first reader) while `rw_mutex`/`writeBlock` guards the data set and is locked/unlocked only by the first reader in and last reader out.
- **Figure 8**: state diagram `Idle (readCount = 0, writeBlock = 1)` → first reader arrives (`wait(mutex)`, `readCount: 0 → 1`, `wait(writeBlock)`, `signal(mutex)`) → `Reading (readCount = k ≥ 1, writeBlock = 0)`; further readers increment `readCount` under `mutex` and enter; `Reading → Idle` when last reader exits; `Idle → Writing` when a writer arrives (`wait(writeBlock)` only if no reader holds it, else waits); while `Writing` new readers block on `writeBlock`; boxes summarise writer arriving during reading and reader arriving during writing (reader blocks holding `mutex`; readers 2..n queue on `wait(mutex)`; writer starves).
- Key asymmetry paragraph: writers always acquire `rw_mutex`, but readers acquire it only when `read_count` goes 0 → 1; while any reader is active `read_count ≥ 1` and `rw_mutex` stays locked, so a writer arriving first blocks at its first line while new readers increment `read_count` under `mutex` and proceed — that is why the first variation gives readers priority and can starve writers.
- Pitfall: readers–writers traps — `read_count` increments/decrements and the `if` tests must be inside `wait(mutex)`/`signal(mutex)`; a reader must not signal `rw_mutex` unless it is the last reader (`read_count == 0`); writers hold `rw_mutex` for the whole write, not just bookkeeping, and never touch `mutex`; Midterm 2022 Q5 trace: writer updating + 3 readers → reader 1 holds `mutex` and blocks on `writeBlock`, readers 2–3 block on `mutex` (for n readers: 1 on `writeBlock`, n − 1 on `mutex`); readers reading + writer arrives → writer blocks on `writeBlock`, new readers enter; writer starves.
- Exam note: Midterm 2019 Q4 (7 marks) and Midterm 2021 Q4 pair the no-busy-waiting semaphore code with readers–writers; Midterm 2022 Q5 (6 marks) four sub-questions — initial values (`readCount = 0`, `mutex = 1`, `writeBlock = 1`), writer updating + 3 readers, writer arriving during reading, writer starvation — answer each with semaphore value/queue state.
- Source note §5.7.2, pp. 220–222; Lecture 04 labels 5.31–5.34; Midterm 2019 Q4, Midterm 2021 Q4, Midterm 2022 Q5, Final 2024 Q1.59.

### 5.7.3 Dining-philosophers problem
- Setting: five philosophers around a circular table, bowl of rice, five chopsticks; philosopher alternates thinking and eating; needs both chopsticks (its left `chopstick[i]` and right `chopstick[(i + 1) % 5]`) to eat from the shared bowl; shared data `semaphore chopstick[5]` initialized to 1.
- Naive solution code: `wait(chopstick[i]); wait(chopstick[(i + 1) % 5]);` eat; `signal` both chopsticks; think.
- **Figure 9**: dining-philosophers circle — `P0`–`P4` in boxes around the table, fork boxes `F0`–`F4` between them; each `Pi` has taken its left fork `Fi` and is blocked waiting for its right fork `F(i + 1) mod 5` (dashed arrows from `Pi` to that fork box, passing outside the hub); center hub `DEADLOCK CYCLE` explains all five hold left fork `Fi` and wait for right fork `F(i+1)`; all five forks held, every philosopher waits in a directed cycle — deadlock.
- Prose: naive solution guarantees no two neighbours eat at the same time but is deadlock-prone and therefore not acceptable (all five pick up left chopstick, every `chopstick[i] = 0`, each blocks forever on right chopstick).
- Three standard remedies: (1) allow at most four philosophers at the table (fifth counting semaphore, e.g. `room = 4`, `wait(room)` before pick-up, `signal(room)` after eating); (2) pick up both chopsticks only if both are available (check and grab inside a critical section, e.g. mutex + local `boolean` availability array, so no one holds one chopstick while waiting); (3) asymmetric acquisition order (odd-numbered philosophers pick up left then right, even-numbered right then left).
- Deadlock-free fix code: `if (i % 2 == 0) { wait(chopstick[i]); wait(chopstick[(i + 1) % 5]); } else { wait(chopstick[(i + 1) % 5]); wait(chopstick[i]); }` then eat and `signal` both.
- Keypoint: deadlock-free ≠ starvation-free — odd/even ordering and the other two fixes remove circular-wait deadlock, but a philosopher can still wait indefinitely if neighbours repeatedly grab forks first; every philosopher must release both forks even on exception in a real implementation.
- Pitfall: naive loop is not wrong because two neighbours eat together (it actually prevents that) but because it can deadlock; convention that `chopstick[i]` is `Pi`'s left fork and `chopstick[(i + 1) % 5]` its right (state your convention); every `wait` needs a matching `signal` on the same chopstick; "allow at most four" needs a fifth counting semaphore, "both or none" needs a critical section around the test, odd/even ordering is also valid.
- Source note §5.7.3, pp. 222–223; Lecture 04 labels 5.35–5.37.

### Exam focus
- Intro: the Chapter 5 syllabus lists *pseudocode* among question types (complete, MCQ, problems, "pseudocode for Chapter 5") and objective items carry 15–20 marks; all algorithm topics in §5.3–§5.7 reduce to six templates; reproduce the template first, explain line by line, and adopt the paper's variable names (`writeBlock` for `rw_mutex`, `readCount` for `read_count`).
- **Six-template table** (direct `data-table`, plain-text caption "Table — Six exam-ready pseudocode templates", allowed to split across pages): Peterson; bounded-waiting `test_and_set`; semaphore without busy waiting; bounded buffer; readers–writers; dining philosophers — each row gives the template to write from memory and a "must-not-forget" list (two processes/atomic loads; cyclic scan and `n − 1` bound; `< 0` blocks / `<= 0` wakes; wait on `empty`/`full` before `mutex`; first reader locks / last reader unlocks; deadlock vs starvation and the three fixes).
- **What past papers asked** bullets: Peterson explain/prove — Midterm 2026 Q3 (6 marks), Midterm 2019b Q5; Midterm 2019b Q7 asks the three requirements separately; Midterm 2019 Q1.10 and Final 2024 Q1.48 traps; semaphores without busy waiting + readers–writers — Midterm 2019 Q4 (7 marks), Midterm 2021 Q4; readers–writers trace — Midterm 2022 Q5 (6 marks) with initial values, writer + 3 readers, reader during writing, writer starvation, plus Final 2024 Q1.59; objective definitions and consequences (Final 2024 Q1.38 race condition, Midterm 2021 Q1.12 data inconsistency, atomicity Midterm 2026 Q1.1 / 2019b Q2.6 / Final 2023 T/F, entry section Final 2023 T/F, incorrect signal/wait order Final 2024 Q1.57–Q1.58, busy waiting Final 2024 Q1.60, incorrect semaphore use deadlock Final 2023 T/F, `empty`/`full` Final 2023 Q2.39); trap wording (Midterm 2026 Q1.7 busy waiting "more desirable" misleading; all requirements needed; queue semaphore allows negative values, busy-waiting version never does).
- Keypoint: five-step answer skeleton — define problem/shared data/critical section; list shared variables and initial values (`mutex = 1`, `empty = n`, `full = 0`; `rw_mutex`/`writeBlock = 1`, `read_count = 0`; `chopstick[5] = 1`); write code with wait/acquire before and signal/release after; for traces draw steps × action × value before → after × wait queue × result; check three requirements + deadlock/starvation.
- Source note: syllabus Chapter 5; Midterm 2019 Q1.10, Q4; Midterm 2019b Q2.6, Q5, Q7; Midterm 2021 Q1.12, Q4; Midterm 2022 Q5; Midterm 2026 Q1.1, Q1.7, Q3; Final 2023 T/F items and Q2.39; Final 2024 Q1.38, Q1.48, Q1.57–Q1.60.

## Exam alignment
- **Syllabus:** question types explicitly include "pseudocode for Chapter 5"; the guide's twelve C-like `code-block`s cover the six required templates plus classical semaphore definition, simple test_and_set/CAS loops, mutex acquire/release, naive dining philosophers and the deadlock-free odd/even fix.
- **Midterms:** Peterson requirements/code/restriction (2019b Q5, 2026 Q3; 2019b Q7 requirements); semaphore without busy waiting and readers–writers (2019 Q4 7 marks, 2021 Q4); readers–writers trace/sub-questions (2022 Q5 6 marks); objective items (2019 Q1.10, 2019b Q2.6, 2021 Q1.12, 2026 Q1.1, Q1.7).
- **Finals:** only verified objective and bounded-buffer items from the transcriptions are cited (2023 T/F items, 2023 Q2.39; 2024 Q1.38, Q1.48, Q1.57–Q1.60). No exam question is reproduced verbatim; each citation appears inline in an `exam-note`, pitfall, source note or Exam-focus bullet.

## Diagrams (all original Typst, captioned, referenced from text)
1. **Figure 1** (§5.1) — race-condition interleaving timeline (T0–T5) for `counter++` (producer, blue) and `counter--` (consumer, rust) from `counter = 5`; T4 writes 6, T5 overwrites with 4.
2. **Figure 2** (§5.2) — general critical-section protocol structure: entry section → critical section → exit section → remainder section, with dashed `do … while (true)` loop band; only the critical section is protected.
3. **Figure 3** (§5.3) — Peterson's solution as two symmetric flows for `P0` and `P1`, showing the wait test `flag[j] && turn == j` and the entry/spin outcome.
4. **Figure 4** (§5.4) — atomic semantics of `test_and_set()` and `compare_and_swap()`: per-instruction code, initial state, P0 first (enters) and P1 second (spins) lanes, exit note, and atomicity banner.
5. **Figure 5** (§5.5) — mutex `acquire()`/`release()` state diagram `Unlocked ↔ Locked`, with spinlock path and blocking path boxes and release banner.
6. **Figure 6** (§5.6) — semaphore `wait()`/`signal()` flow with count and waiting queue: `value = −2`, queue `P3 → P4` (FIFO), three value regimes.
7. **Figure 7** (§5.7.1) — bounded-buffer ring buffer with `n = 6`, items A–D in slots 0–3, `out = 0`, `in = 4`, `empty = 2`, `full = 4`, and `mutex` card.
8. **Figure 8** (§5.7.2) — readers–writers state diagram Idle / Reading / Writing with transition labels and arrival-during-reading/writing boxes.
9. **Figure 9** (§5.7.3) — dining-philosophers circle `P0`–`P4` and forks `F0`–`F4` with all five holding left and waiting right (dashed arrows) forming the deadlock cycle.

## Captioned tables (5 numbered + 1 plain exam table)
1. **Table 1** (§5.1) — outcome of all 20 interleavings of the six machine steps.
2. **Table 2** (§5.2) — the three critical-section requirements with textbook definition and example violation.
3. **Table 3** (§5.3) — step-by-step Peterson trace when P0 and P1 both want to enter.
4. **Table 4** (§5.5) — spinlock (busy waiting) versus blocking mutex lock.
5. **Table 5** (§5.6) — step-by-step trace of `wait(S)` / `signal(S)` for two processes competing for one resource (`S = 1`).

Unnumbered: "Table — Six exam-ready pseudocode templates" (Exam focus) is a direct `data-table` with a plain-text caption so it can break across pages without leaving a blank half-page.

## Worked examples (3 `#example` boxes)
1. How often does the interleaving go wrong? (§5.1) — all 20 orders, Table 1; the `counter = 1` Lab 3 variant.
2. Both processes try to enter at the same time (§5.3) — Peterson trace, Table 3.
3. Binary semaphore `S = 1` used for mutual exclusion (§5.6) — two-process trace, Table 5.

Embedded traces outside `#example` boxes: readers–writers scenarios for Midterm 2022 Q5 (in the §5.7.2 exam note and pitfall), dining-philosophers deadlock sequence (prose after the naive code), and semaphore deadlock `P0`/`P1` grid (§5.6 "Deadlocks and starvation").

## Exam-note boxes (5)
- §5.3 — Midterm 2026 Q3 (6 marks) and Midterm 2019b Q5 Peterson answer chain.
- §5.4 — atomicity definition and busy-waiting disadvantage items (Midterm 2019b Q2.6, 2026 Q1.1, Final 2023 T/F, Final 2024 Q1.60; link to 2019/2021 Q4).
- §5.6 — the no-busy-waiting semaphore question (Midterm 2019 Q4 7 marks, Midterm 2021 Q4).
- §5.7.1 — Final 2023 Q2.39 bounded-buffer `empty`/`full` semaphores.
- §5.7.2 — readers–writers pairing (Midterm 2019 Q4, 2021 Q4) and Midterm 2022 Q5 (6 marks) four sub-questions.

## Other template components
- **Definitions (4):** race condition (§5.1); mutex lock (§5.5); counting vs binary semaphore (§5.6); deadlock and starvation (§5.6).
- **Keypoints (6):** §5.1 (bug is missing mutual exclusion); §5.2 (exam wording of progress + speed assumptions); §5.3 (restriction sentence: two processes + atomic load/store + modern-architecture caveat); §5.7.1 (order of `wait()` matters); §5.7.3 (deadlock-free ≠ starvation-free); Exam focus (five-step answer skeleton).
- **Pitfalls (9):** one each in §5.1, §5.2, §5.3, §5.4, §5.5, §5.6, §5.7.1, §5.7.2, §5.7.3.
- **Source notes (10):** §5.1–§5.6 (6), §5.7.1–§5.7.3 (3), Exam focus (1). Page numbers are the textbook's printed pages (verified against the extracted text), not PDF page numbers.
- **Code blocks (12):** producer/consumer counter (§5.1); Peterson (§5.3); `test_and_set` + `compare_and_swap` definitions, simple loops, bounded-waiting algorithm (§5.4); mutex acquire/release (§5.5); classical busy-waiting semaphore and queue semaphore (§5.6); bounded buffer (§5.7.1); readers–writers (§5.7.2); naive dining philosophers and odd/even fix (§5.7.3).
- **Other components used:** `diagram` (9), `code-block` (12), `data-table` (5 numbered + 1 plain), `obox` (2, mutex diagram), `opill` (2, race timeline), `harr` (5, diagrams), `varr` (2, semaphore diagram), `state-node` (6, mutex and readers–writers state diagrams), `exam-note` (5), `pitfall` (9), `example` (3), `definition` (4), `keypoint` (6), `source-note` (10).

## Verification
- Compiled with Typst 0.15.1 with zero errors and zero warnings; `pdfinfo` reports 22 A4 pages (within the 12–22 target); final PDF written to `data/study-guides/os/pdfs/os-ch5-synchronization.pdf`.
- Rendered pages at 80 dpi with `pdftoppm` and visually checked the cover, contents, diagram pages (race timeline, CS structure, Peterson flow, atomic semantics, mutex states, semaphore flow, ring buffer, readers–writers states, dining-philosophers circle), worked-example tables, Exam focus and final page; no overlaps, clipping or split keypoint.
- Only the assigned guide source, its PDF and this coverage note were created/edited; no shared template/library files, other chapters, data files or repo config were modified; no commit or push was made.
- `==` headings appear in the exact required order (8 headings); all 9 required diagrams carry captions and are referenced from the text; every `#diagram` has a `caption:`.

## Weak spots / caveats
- **Length at the cap:** 22 A4 pages is the upper bound of the 12–22 target (existing OS guides run 20–25). During trimming from the first draft (25 → 22 pages) four optional extras were removed: a 4-process counting-semaphore worked example/table, a two-semaphore deadlock diagram, a Peterson shared-state mini diagram, and a bounded-waiting hand-off figure; their content is carried by prose, code and the remaining required 9 diagrams. The busy-waiting-versus-queue comparison table was also folded into the semaphore figure/code and the §5.6 pitfall.
- **Unnumbered Exam-focus table:** the six-template table is a plain `data-table` with a text caption rather than a `figure` table so it can split across pages; it is not in the numbered Table sequence (Tables 1–5).
- **Lab 3 Java bridge:** the Java `spaces`/`elements` single-producer/single-consumer variant is discussed only in the §5.7.1 pitfall (no separate code block); the Java implementation itself is Lab 3 material, not textbook §5.7.1.
- **Textbook edition:** all page references are to Silberschatz 9e printed pages; the guide uses the book's `rw_mutex` and explicitly maps it to Midterm 2022's `writeBlock` and `readCount`/`read_count`.
- **Exam citations:** only items present in the extracted transcriptions are cited; no question is transcribed verbatim, and objective items are paraphrased. Final 2023/2024 items are cited only where the transcription was legible and verified against the guide's facts.
- **Typst layout specifics:** the §5.7.2 readers–writers section leaves some bottom whitespace because Figure 8 floats to the following page to stay whole; the final page ends cleanly with keypoint + source note. If edited later, re-check that the guide stays ≤ 22 pages and that `#keypoint` is not split across pages.
