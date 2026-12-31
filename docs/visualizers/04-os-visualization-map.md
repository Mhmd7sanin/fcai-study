# 04 · OS Visualization Map (CS341 — Operating Systems)

> **Source fidelity (doc 01 §0) — audited 2026-12-31 against the prof sources:**
> - Textbook in repo: **Silberschatz, *Operating System Concepts*, 9th ed.**
>   (`subjects/os/Book/Abraham Silberschatz-Operating System Concepts (9th,2012.12).pdf`)
> - Chapter PDFs in `subjects/os/chapters/` are the prof's slides
>   ("Modified By Dr. Khaled Wassif"); labs in `subjects/os/labs/`
>   (Lab 4 scheduling, Labs 5–6 memory) carry the worked parameters.
> - **Scope authority is `subjects/os/Exam syllabus.txt`**, whose Ch 6 list
>   ("fcfs, sjf, srtf, priority, rr, multilevel queue, multiple processor,
>   algorithm evaluation, queueing models, simulations") and Ch 9 list
>   (incl. LFU/MFU, page buffering, working-set, page-fault frequency) are
>   broader than `os.subject.json` sections — where they differ, follow the txt.
> - Study guides `scripts/study-guide-generation/typst/os/` encode the same
>   examples (e.g. Ch 6 criteria formulas, Ch 8 EAT worked example).

**Shipped-viz fidelity audit (wave 1):**

| Visualizer | Prof parameters adopted | Source |
|---|---|---|
| CPU scheduling | FCFS/SJF/SRTF(preemptive SJF)/Priority/RR — exactly prof Ch 6.3 set, **no HRRN and no "ACS" algorithm** (searched labs/chapters/guide/bank 2026-12-31: Lab 4 lists only FCFS, SJF(+SRTF), Priority, RR; **CS = context-switch overhead cost, not an algorithm** — UI labels it "Context-switch cost (CS)" with the Lab 4 helper text); priority = smallest integer highest, nonpreemptive worked variant, ties FCFS; waiting = start − arrival, turnaround = waiting + burst, response = first-run − arrival; starvation→aging note; presets = prof's own sets (guide §6.3 five-process set with FCFS 7.20/11.00, SJF 6.20/10.00, Priority 7.80/11.60 goldens; Lab 4 q=10 example FCFS 28/SJF 13/RR 23; Lab 4 CS example + book §6.3.2 set); **context-switch overhead per Lab 4 rules** (CS on every move to a different job, first job free, switch belongs to next job, RR expiry-arrival queues first) with Lab 4's J1–J5 golden chart (FCFS 4 CS → 6.8/11.8; RR q=3 9 CS → 12.6/17.6) + switch-count/utilization metrics | Ch 6 slides, Lab 4 (CPU Scheduling + Context Switching), guide os-ch6 |
| Paging toy deviations (logged) | Default page table + TLB capacity 2 are toy scales (like the prof's own 32-byte-memory slide) chosen so TLB eviction is visible; EAT numbers are the book's (100/20 ns). | Ch 8 slides/guide os-ch8 |
| Process-state context switch | Dispatch now plays an explicit context-switch step (save outgoing state in PCB → load incoming from PCB; idle-entry variant) | Ch 3 §3.2, Lab 4 definition |
| Paging + TLB | (p,d) split; TLB hit/miss paths; **EAT panel with book numbers t_mem=100 ns, t_TLB=20 ns**, α = observed hit ratio (book: α=.80→140 ns); toy page sizes mirror prof's own toy scales (32-byte memory/4-byte pages slide) | Ch 8 slides §§8.5–8.6, guide os-ch8 |
| Process states | Trigger labels verbatim: **Admitted · Scheduler dispatch · Interrupt · I/O or event wait · I/O or event completion · Exit**; no Waiting→Running arrow | Fig. 3.2 via guide os-ch3 |

**Legend** — Type: **A** = animated version of an existing static
poster (`fence.tsx` — cheap, high coherence) · **B** = step-player
simulation (inputs → steps → narration) · **C** = interactive
calculator/explorer (sliders, no trace). Priority: **P0** build in
first OS wave · **P1** second wave · **P2** polish · **—** static
poster is enough (already exists).

Existing OS posters: `os-dual-mode`, `os-storage-hierarchy`,
`os-process-states`, `os-ipc`, `os-bounded-buffer`, `os-paging`,
`os-segmentation`, `os-page-fault`, `os-fragmentation`,
`os-thrashing` (+ `gantt`/`memmap` parametric fences).

---

## Ch 1 — Introduction (1.1–1.12)

| Section | Viz | Type | Pri | Spec sketch |
|---------|-----|------|-----|-------------|
| 1.2/1.3 Computer-system organization/architecture | **Interrupt & device polling timeline**: CPU ↔ device controller, interrupt vector steps | B | P1 | `ws`: interleave CPU bursts and I/O waits; narration on DMA-vs-interrupt contrast (1.5) |
| 1.6–1.9 (process/memory/storage/protection mgmt) | Poster already covers (`os-storage-hierarchy`) | A | — | unchanged |
| 1.10 Kernel data structures (exempt) | — | — | — | out of syllabus |

## Ch 2 — OS Structures (2.1–2.7, 2.10)

| Section | Viz | Type | Pri | Spec sketch |
|---------|-----|------|-----|-------------|
| 2.3/2.4 System calls | **System-call journey**: user program → trap → mode switch → kernel param check → handler → return (`os-dual-mode` poster animated) | B | P1 | inputs: pick syscall (`read`, `fork`, `exit`); FSM renderer with user/kernel zones; step kinds `syscall.trap`, `.validate`, `.return` |
| 2.2/2.5 CLI & system programs | Shell command → program load mini-sequence | B | P2 | ties to Lab 1 Linux commands |
| 2.10 System boot | **Boot sequence stepper**: BIOS/UEFI → bootloader → kernel init → init processes | B | P2 | FSM/timeline; low exam weight, cheap to build on TimelineRenderer |
| 2.7 Monolithic vs microkernel | Static comparison poster (new fence diagram) | A | P2 | no player needed |

## Ch 3 — Processes (3.1–3.6) · Lecture 03 · Labs 1–2

| Section | Viz | Type | Pri | Spec sketch |
|---------|-----|------|-----|-------------|
| 3.1 Process concept + state diagram | **Process state machine, animated** (`os-process-states` poster → player): tokens move New→Ready→Running→Waiting→Terminated as events fire | A/B | **P0** | FSM renderer; inputs: event buttons (I/O request, I/O complete, quantum expire…) build a step trace; this is the canonical "watch the states" demo |
| 3.2 Process scheduling (queues!) | **Ready-queue diorama**: dispatcher picks head of ready queue; I/O queue block/unblock | B | **P0** | shares Timeline/FSM machinery with Ch 6; narration introduces dispatch overhead — bridge viz into scheduling |
| 3.3 Operations on processes | **fork()/exec()/wait() tracer**: process tree grows/shrinks; zombie → orphan → reaped narration | B | P1 | TreeRenderer variant (process tree, not binary) — labeled edges (fork/exit); very high "aha" value |
| 3.4/3.5 IPC: shared memory vs message passing | **Bounded-buffer poster → player** (`os-bounded-buffer`): producer/consumer items enter/leave the buffer cells | A/B | **P0** | ArrayRenderer buffer + two process tokens; full/empty narration sets up Ch 5 semaphores |
| 3.4 Message queue | **Message-passing sequence**: send/receive with queue depth readout | B | P1 | socket/pipe flavor selector (direct/indirect addressing narration) |
| 3.6 Client–server (sockets, RPC) | **Connection handshake timeline**: client/server/router boxes, SYN→ACK→data steps | B | P2 | DAG/sequence renderer; exam-light chapter section |

## Ch 5 — Process Synchronization (5.1–5.7) · Lecture 04 · Lab 3 — *the* OS viz chapter

| Section | Viz | Type | Pri | Spec sketch |
|---------|-----|------|-----|-------------|
| 5.1/5.2 Background + critical-section problem | **Race-condition animator**: two processes share `counter`; interleaving picker (auto / step / slider) shows **lost update** live; then same run **with a lock** | B | **P0** | GridRenderer (shared cell) + two code panes with the executing line lit; the single most persuasive sync demo — build first in Ch 5 wave |
| 5.3 Peterson's solution | **Peterson two-thread timeline**: `flag[]`/`turn` cells update per step; both threads' PCs march; invariant chip "never both in CS" | B | P1 | same dual-pane shell as race animator (reuse!) |
| 5.4 Synchronization hardware | Atomic `test_and_set`/`compare_and_swap` micro-steps on a register cell | B | P1 | GridRenderer; narrate why a disabled-interrupt lock fails on multiprocessors (→ §6.5 link) |
| 5.5 Mutex locks | **Mutex lock/unlock trace**: acquire spin → critical section → release; `acquire()` blocked-thread counter | B | **P0** | extends race animator (the "with lock" mode formalized) |
| 5.6 Semaphores | **Semaphore playground**: counting semaphore value + wait queue; producer–consumer rebuilt *on semaphores* (`mutex`, `empty`, `full`) | B | **P0** | Grid (cells with counts) + queue; step kinds `sem.wait-block`, `.wait-pass`, `.signal-wake` — students must hand-trace exactly this on exams |
| 5.7 Classic problems | **Dining philosophers**: table ring, chopstick locks, deadlock detector chip lights when cycle forms; **readers–writers**: shared/exclusive mode badges; **bounded buffer** semaphore version (links §3.5) | B | P1 (dining P0-adjacent — iconic) | FSM/ring layout; dining uses ArrayRenderer ring; deadlock cycle highlight = gold role |

## Ch 6 — CPU Scheduling (6.1–6.3, 6.5, 6.8; 6.4/6.6/6.7 excluded) · Lecture 05 · Lab 4

| Section | Viz | Type | Pri | Spec sketch |
|---------|-----|------|-----|-------------|
| 6.1 Basic concepts (CPU/I/O bursts, scheduler, dispatcher) | **Burst-cycle animator**: one process alternates CPU burst ↔ I/O wait on a timeline; dispatcher step called out | B | P1 | TimelineRenderer single-lane; sets up all algorithms below |
| 6.3 Algorithms: FCFS, SJF (NP/P), SRTF, RR, Priority (+aging) | **CPU Scheduling Player** — inputs: process table (arrival, burst, priority), algorithm select (+quantum for RR); outputs: Gantt (existing fence style, animated), ready-queue panel per step, metrics panel (avg waiting/turnaround/response, utilization) with per-process bars | B | **P0** | TimelineRenderer + machine; step kinds `sched.dispatch`, `.preempt`, `.block`, `.complete`, `.arrive`; **compare mode** (two algorithms, same input, stacked Gantts) P1; preset = textbook examples |
| 6.2 Criteria | Metrics panel doubles as the teaching surface (formulas shown live: waiting = start − arrival…) | C | P0 (bundled) | narration under each metric chip |
| 6.5 Multiple-processor | Load-balancing mini-board: 2–4 CPUs, tasks assigned, idle CPU highlighted | B | P2 | GridRenderer of CPU boxes; syllabus-light |
| 6.8 Algorithm evaluation | **Monte-Carlo evaluator**: generate N random workloads, run FCFS vs SJF vs RR, plot avg waiting bars | C | P1 | reuses machines headlessly (no traces) — analysis panel, not player |

## Ch 8 — Main Memory (8.1–8.6) · Lecture 06 · Labs 5–6

| Section | Viz | Type | Pri | Spec sketch |
|---------|-----|------|-----|-------------|
| 8.2 Swapping | Swap-out/in of a process image; ready-queue presence toggles | B | P2 | GridRenderer segments |
| 8.3 Contiguous allocation | **Allocation playground**: free-block list (`memmap` poster animated), allocate/free ops, external-fragmentation readout; **first-fit vs best-fit vs worst-fit** selector with divergence narration | A/B | **P0** | GridRenderer proportional blocks (existing fence language); inputs: process sizes + click block to free |
| 8.3 (cont.) | **Compaction stepper**: holes slide together step-by-step | B | P1 | same grid machine, `compact` op |
| 8.4 Segmentation | **Segmented translation**: logical (s, d) → segment table walk → physical | B | P1 | GridRenderer tables; overlap/limit traps narrated |
| 8.5 Paging | **Paging translation player** (`os-paging` poster animated): logical address → page number/offset split → page table walk → frame | A/B | **P0** | inputs: page size (2^k), logical address, editable page table; step kinds `tlb`… (no, TLB is CAO/OS crosslink below) `page.walk`, `.hit`, `.invalid` |
| 8.6 Structure of page table | **Multi-level page table explorer**: 2-level walk with per-level index split; memory-access count readout (1 vs 2 vs 4) | B | P1 | FSM/Grid hybrid; motivates TLB |

## Ch 9 — Virtual Memory (9.1–9.6) · Lecture 07

| Section | Viz | Type | Pri | Spec sketch |
|---------|-----|------|-----|-------------|
| 9.2 Demand paging | **Page-fault lifecycle** (`os-page-fault` poster animated): trap → validate → frame grab → disk read (animated progress) → update tables → restart instruction | A/B | **P0** | pins the 6-step fault procedure students must write out |
| 9.2 + 8.5 | **TLB memo**: TLB hit/miss steps bolted onto the paging player (toggle) | B | **P0** (bundled w/ paging) | EAT calculator readout; bridges to CAO Ch 5 |
| 9.4 Page replacement | **Replacement player**: reference string input, frame count, policy select (FIFO / LRU / Optimal / Second-Chance(Clock)); frames grid with age/recency markers, fault counter, Belady demo preset (`1,2,3,4,1,2,5,1,2,3,4,5` @ 3 vs 4 frames) | B | **P0** | GridRenderer; step kinds `repl.hit`, `.fault-eviction`; OPT needs future-knowledge narration ("the OS can't do this — it's the yardstick") |
| 9.3 Copy-on-Write | **CoW fork sequence**: parent/child page tables share frames (refcount badges) → write triggers copy | B | P1 | GridRenderer two-table view; fork() link back to 3.3 |
| 9.5 Frame allocation | Equal vs proportional allocation split bars | C | P2 | slider-driven |
| 9.6 Thrashing | Working-set graph + fault-rate curve (`os-thrashing` poster → interactive): multiprogramming degree slider, CPU utilization cliff | A/C | P1 | Timeline/line-chart panel; narration on why CPU util *drops* |

## OS build order (waves)

```
Wave 1 (engine-proof siblings):  Process state machine (3.1) → CPU scheduling player (6.3) → Paging+TLB (8.5/9.2)
Wave 2:                          Page replacement (9.4) → Contiguous allocation (8.3) → Race animator + mutex (5.2/5.5)
Wave 3:                          Semaphore producer-consumer (5.6) → Bounded buffer IPC (3.5) → fork/exec tracer (3.3)
Wave 4:                          Dining philosophers, readers-writers, Peterson (5.3/5.7) → CoW, multi-level PT, swapping (9.3/8.6/8.2) → system-call journey (2.3), boot (2.10), thrashing slider (9.6)
```

Cross-links to wire (doc 01 §12): every Wave-1+ viz page links to
its chapter study guide; paging/TLB ↔ CAO cache pages cross-link
(shared vocabulary: hit/miss, EAT/AMAT).
