# 05 · CAO Visualization Map (CS331 — Computer Architecture & Organization)

> **Source fidelity (doc 01 §0) — audited 2026-12-31 against the prof sources:**
> - Textbook in repo: Patterson & Hennessy, *Computer Organization and
>   Design: The Hardware/Software Interface* (`subjects/coa/Book/…`),
>   MIPS-oriented chapters as listed in `subjects/coa/Exam syllabus.txt`.
> - Lectures 01–11 by Dr. Laila Al-Safoury (`subjects/coa/lectures/`),
>   esp. Lec 09 Pipeline, Lec 10 Hazards, Lec 11 Hazards Datapath;
>   Labs 1–5 (QtSpim MIPS) fix instruction/register naming.
> - Study guides `scripts/study-guide-generation/typst/coa/` (ch4/ch5)
>   carry the worked examples and exam recipes.

**Shipped-viz fidelity audit (wave 1):**

| Visualizer | Prof parameters adopted | Source |
|---|---|---|
| Pipeline & hazards | Stages IF·ID·EX·MEM·WB; **forwarding (bypassing)** by distance: 1→EX/MEM, 2→MEM/WB, 3→register-file write-first-half/read-second-half (no forward, no stall); **load-use = exactly one bubble**; stall/bubble terminology as in Lec 10–11 | Lec 09–11, guide ch4 §4.7 |
| Cache mapping | tag:index:offset split (block address = tag:index); **valid bit** named explicitly; **textbook preset = P&H §5.3 trace** (8 one-word lines, refs 22,26,22,26,16,3,16,18,16 → 4/5 hit/miss split reproduced in tests); AMAT terms (hit time / miss rate / miss penalty) reserved for the §5.4 stepper | Lec 11 + book §5.3, guide ch5 |

**Legend** — Type: **A** animated existing poster · **B** step-player
simulation · **C** interactive calculator/explorer. Priority P0/P1/P2.
Existing CAO posters: `coa-cpu-time`, `coa-amdahl`, `coa-mips-formats`,
`coa-pipeline`, `coa-hazard`, `coa-datapath`, `coa-cache`
(+ parametric `gantt`/`memmap` fences).

---

## Ch 1 — Computer Abstractions & Technology (1.1–1.13)

| Section | Viz | Type | Pri | Spec sketch |
|---------|-----|------|-----|-------------|
| 1.6 Performance (`coa-cpu-time` poster) | **Performance equation explorer**: sliders for IC, CPI, cycle time → CPU time readout; "which knob matters?" narration | C | P1 | cheap, high exam leverage (formula questions) |
| 1.6 + 1.9/1.10 Amdahl's law (`coa-amdahl`) | **Amdahl slider**: fraction enhanced vs speedup factor, live curve + ceiling callout | C | P1 | paired with above on one page |
| 1.2 Eight Great Ideas / 1.4 Under the covers | Static poster is the right medium | A | — | unchanged |
| 1.7 Power wall | Static + numbers strip | A | P2 | no player |

## Ch 2 — Instructions: Language of the Computer (2.1–2.14 excl. 2.8, 2.9) · Lectures 02–05 · Labs 2–5

| Section | Viz | Type | Pri | Spec sketch |
|---------|-----|------|-----|-------------|
| 2.4 Signed/unsigned numbers | **Number-representation studio**: decimal ⇄ binary ⇄ hex ⇄ two's complement, bit-flip playground, overflow flag demos | C/B | **P0** | ArrayRenderer bit cells (32); narration per conversion step; Lab 2/3 direct support |
| 2.5 Representing instructions (`coa-mips-formats`) | **MIPS encoding builder**: pick format (R/I/J), fill opcode/rs/rt/rd/shamt/funct or address/offset, bits assemble live; decode mode (bits → fields → mnemonic) | B | **P0** | DagRenderer-lite field boxes; sign-extension of I-immediates narrated (feeds 2.10) |
| 2.6 Logical operations | Bit-by-bit AND/OR/NOR/shift animator over two operands; shift-left ×2^k narration (Lab 5 loops context) | B | P1 | ArrayRenderer; pair with 2.7 |
| 2.7 Decisions (branches/jumps) | **Branch PC animator**: `beq` taken/not-taken → PC = PC+4 vs PC+4+offset<<2; `j`/`jal` target formation | B | **P0** | small datapath slice (PC, adder, mux) — Grid/FSM hybrid; sets up control hazards (4.8) |
| 2.10 Addressing for 32-bit immediates | `lui`+`ori` pair assembler (upper/lower halves), `lw` offset sign-extension walkthrough | B | P1 | extends encoding builder |
| 2.2/2.3 Operations & operands (registers/memory) | Register-file/memory browser mini-viz: `$t0` writes land, `lw/sw` address math `base+offset` | B | P1 | GridRenderer; Lab 3 (syscalls & arithmetic) + Lab 4 (QtSpim conditionals) companion |
| 2.12/2.13 Translating & starting a program, C sort example | **Compiler/assembler pipeline poster→steps**: C → asm → machine code chips | B | P2 | Timeline of translations; the C-sort tie-in can deep-link a sorting viz later (Algorithms subject) |
| 2.14 Arrays vs pointers | Address arithmetic animator: `a[i]` ≡ `*(a+i)`; array in memory grid, pointer walks | B | P2 | GridRenderer; bridges to DS subject |

## Ch 4 — The Processor (4.1–4.10) · Lectures 06–11 · Labs 3–5
*The CAO viz core. Textbook figs: single-cycle datapath (Fig 4.17-ish),
pipelined datapath with forwarding (Fig 4.49-ish) — our `coa-datapath`
and `coa-pipeline`/`coa-hazard` posters already encode this vocabulary;
players animate the same drawings.*

| Section | Viz | Type | Pri | Spec sketch |
|---------|-----|------|-----|-------------|
| 4.3/4.4 Building a datapath; simple implementation | **Single-Cycle Datapath Stepper**: choose instruction (`lw`, `sw`, `R-type`, `beq`), run ONE instruction cycle-by-cycle: IF (PC, IMem) → ID (RegFile) → EX (ALU op + control signals table lights) → MEM → WB; active path traced in gold on the datapath poster-layout (authored SVG, DagRenderer over a *fixed* graph); register/memory values update; control-signal table (RegDst, ALUSrc, MemtoReg, RegWrite, MemRead/Write, Branch, ALUOp) filled per step | B | **P0** | the flagship CAO viz; step kinds `dp.if`…`.dp.wb`; narration = what flows on the highlighted wires this stage |
| 4.2 Logic design conventions | Mux/ALU mini-gates primer chips | C | P2 | only if datapath stepper playtests demand it |
| 4.5 Overview of pipelining (`coa-pipeline`) | **Pipeline wave player**: instruction list × cycle grid fills diagonally; stage lanes IF…WB; CPI/speedup readouts vs single-cycle | A/B | **P0** | TimelineRenderer (Gantt of instructions!) — reuses OS scheduling gantt machinery, lovely symmetry for students |
| 4.6 Pipelined datapath & control | Forwarding datapath poster → per-instruction operand-route highlighting (EX/MEM→EX, MEM/WB→EX arrows light) | B | **P0** (with hazards) | same authored graph as single-cycle + forwarding muxes — one graph, two modes |
| 4.7 Data hazards: forwarding vs stalling (`coa-hazard`) | **Hazard animator**: instruction sequences (preset textbook hazards: RAW ALU→ALU fwd, load-use bubble, write-first-half register read); stall counter + bubble cells inserted live; CPI recomputed per fix strategy | B | **P0** | inputs: hand-built instruction sequence (text chips); toggle forwarding on/off shows bubble difference — *the* exam topic (Lectures 10–11) |
| 4.8 Control hazards | Branch-decision delay slots: predict-taken/not-taken toggle, flush counter, penalty cycles | B | P1 | extends 2.7 branch animator into pipeline view |
| 4.9 Exceptions | **Exception sequence**: overflow/interrupt mid-pipeline → EPC/cause registers, pipeline flush, handler entry; narration distinguishes interrupts vs exceptions | B | P1 | FSM over pipeline stages; static-friendly, animated cheaply on wave player |
| 4.10 ILP (superscalar/VLIW overview) | Static poster + issue-width slider (C) | C | P2 | syllabus tail; slider on CPI model |

## Ch 5 — Large and Fast: Exploiting Memory Hierarchy (5.1–5.5)

| Section | Viz | Type | Pri | Spec sketch |
|---------|-----|------|-----|-------------|
| 5.3 Basics of caches (`coa-cache`) | **Cache Mapping Player**: parameters (size, block size, associativity, replacement); address input splits tag/index/offset live; sets grid lights the probed set, hit/miss narration, block fill on miss (+eviction when needed); direct-mapped / set-assoc / fully-assoc selector with same address trace replayed across policies | B | **P0** | GridRenderer sets×ways (existing poster language); preset trace = addresses colliding in direct-mapped |
| 5.4 Measuring/improving cache performance | **AMAT stepper**: hit time, miss rate, miss penalty sliders → AMAT equation narrates per miss; multi-level (L1/L2) toggle | C/B | P1 | pairs with cache player; TLB-hit term links OS Ch 9 |
| 5.2 Memory technologies / 5.5 Dependable hierarchy | Static hierarchy poster (exists via OS `os-storage-hierarchy` cross-link) | A | — | unchanged |
| (cross-link) Virtual memory | OS paging player (doc 04) + here: VA→PA with cache-under-TLB note | B | P1 | one cross-link chip each way; no duplicated machine |

## CAO build order (waves)

```
Wave 1:  Cache mapping player (5.3) → pipeline wave (4.5) → hazard animator (4.7)
Wave 2:  Single-cycle datapath stepper (4.4) → MIPS encoding builder (2.5) → number studio (2.4)
Wave 3:  Branch PC (2.7) → memory/register browser (2.2/2.3) → AMAT stepper (5.4) → logical ops (2.6)
Wave 4:  Control hazards (4.8), exceptions (4.9), perf-equation/Amdahl explorers (1.6), addressing pair (2.10)
```

Rationale: Wave 1 reuses Timeline/Grid renderers (cheapest CAO wins,
cache + hazards are the highest-yield exam topics). The datapath
stepper is Wave 2 only because its authored SVG graph is the most
labor-intensive asset in the whole program — it deserves the engine
already battle-tested by RB/OS waves.
