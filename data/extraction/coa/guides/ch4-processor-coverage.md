# Chapter 4 — The Processor: coverage notes

Companion to `data/study-guides/coa/pdfs/ch4-processor.pdf` (24 A4 pages; source `scripts/study-guide-generation/typst/coa/ch4-processor.typ`).
Heading order: `== 4.1` … `== 4.10`, ending `== Exam focus`. All content is grounded in the extracted 5th-edition Chapter 4 (`C:/Users/LOQ/AppData/Local/Temp/coa-txt/ch4a.txt`, `ch4b.txt`) plus the past-exam transcriptions (`data/extraction/coa/exam-transcriptions.md`).

## Section-by-section coverage

### 4.1 Introduction
- Datapath/control split; the working instruction subset (R-format, lw/sw, beq, j) and opcodes; the CPU-time identity; single- vs multi- vs pipelined bargain (CPI vs clock period).
- Tables: instruction subset (with opcodes); three-scheme comparison (clock set by, CPI, where examined).
- Definition box: datapath and control. Source note flags that multi-cycle is not in the 5th-edition Chapter 4.

### 4.2 Logic Design Conventions
- Combinational vs state elements; edge-triggered clocking; per-element table (PC, IM, register file, DM, ALU, MUX/sign-extend/shift, pipeline register).
- Two rules (only state elements have clock inputs; no combinational feedback) and the write-edge/read-comb register file with first-half/second-half write/read in the pipeline.

### 4.3 Building a Datapath
- Incremental build: R-format (dedicated PC+4 adder), load/store (sign-extend, ALUSrc, MemtoReg, RegDst MUXes), branch (shift-left-2, second branch adder, PCSrc = Branch ∧ Zero), jump (26-bit field, PC+4 high nibble).
- Figure 1 (single-cycle datapath overview). Per-instruction hardware-use table (IM/Reg/ALU/DM rows for R, lw, sw, beq, j).
- Exam notes: 2017 Q1(a)–(b) shift-left-2; Midterm 2026 P2 Q1 single vs two memories; 2009 Q3 adjacent-MUX reasoning strategy.

### 4.4 A Simple Implementation Scheme
- Two-level decoding; ALU control table (ALUOp 00/01/10 with funct codes add 100000, sub 100010, AND 100100, OR 100101, slt 101010).
- 9-bit control word: keypoint with MSB→LSB order; Figure 4.18 table (R 100100010₂=290, lw 011110000₂=240, sw 010001000₂=136, beq 000000101₂=5, X as 0); per-bit explanations; PCSrc-derived pitfall.
- Worked example A: single-cycle control signals for `add`, `lw`, `sw`, `beq` with 9-bit words and decimals.
- Worked example B: Midterm 2026 P2 Q2 — decode (290)₁₀ = 100100010₂ into fields → R-format.
- Single-cycle `lw` walk-through; timing table (lw 800 / sw 700 / R 600 / beq 500 ps); single-cycle performance exam note (80,000 vs 63,000 ps).
- Multi-cycle section with the 2009 Q2 exam note (three reasons + CPI trade-off).

### 4.5 An Overview of Pipelining
- Laundry analogy; throughput vs latency definition; five-stage table (work, hardware, delay).
- Figure 2 (five-stage pipeline + four pipeline registers; control grouped by consuming stage).
- Worked example: three `lw` (staggered chip table; 2400 vs 600 ps; 1400 vs 2400 ps completion; N+4 fill).
- Pipeline-friendly MIPS properties; hazard overview table (structural/data/control with solutions); three-scheme comparison table (8 properties).
- Exam note: how to fill 2009/2011/2014 pipeline tables (single / multi / pipelined / best-performance conventions).

### 4.6 Pipelined Datapath and Control
- Pipeline register table with textbook widths (IF/ID 64, ID/EX 128, EX/MEM 97, MEM/WB 64; +5-bit destination → 133/102/69).
- Control grouped by stage: EX 4 bits, MEM 3, WB 2; destination-register-number fix (Figure 4.41).
- Worked example: hazard-free five-instruction staggered table (9 cycles, column-by-column read).
- "Reading pipeline figures" (multiple-clock vs single-clock diagrams); diagram-drawing pitfall; exam note on where each control bit is consumed.

### 4.7 Data Hazards: Forwarding versus Stalling
- Dependence vs hazard; value-availability timeline (ID/EX, EX/MEM, MEM/WB, register file).
- Forwarding code table (00/10/01); Figure 3 (forwarding paths + forwarding unit, EX/MEM priority, `$zero` guard).
- Verbatim forwarding conditions for ForwardA (and ForwardB symmetric), incl. the `not(EX hazard)` double-hazard clause; double-data-hazard walkthrough (`add $1,$1,$2/3/4`).
- Load-use hazard: prose + hazard-detection condition; worked example chip table (`lw $2,20($1); and; or; add` — 1 bubble, 9 cycles, CPI 2.25); stall actions (freeze PC/IF/ID, zero ID/EX control); Figure 4 (hazard-detection + forwarding rule panels).
- Store-data elaboration: lw→sw (0 stalls with MEM-stage forwarding vs 2 stalls otherwise), sw→lw same-address (no stall, in-order MEM), lw→sw-address (still 1 stall); worked store-to-load comparison table.
- Software fix: textbook scheduling example (13 → 11 cycles by moving `lw $t4` up).
- Exam note: hazard-identification recipe for 2016 Q1, 2011 Q7, 2009 Q4(b)–(c) (distance 1 → EX hazard, distance 2 → MEM hazard, load distance 1 → 1 stall; separate hardware/software fix lists).

### 4.8 Control Hazards
- Branch resolved in MEM; target arithmetic (40 + 4 + 7×4 = 72); 3-cycle taken penalty.
- Technique table (stall / predict-not-taken / branch-in-ID / dynamic prediction / delayed branch) + prose for each, incl. 1-bit (80%) and 2-bit (90%) predictor math, BTB, delay-slot strategies a/b/c, conditional moves.
- Exam note: branch arithmetic and penalty counting (3 / 1 / 0 bubbles; misprediction counts).
- Worked example: full 2009 Q4 — (a) 12-cycle chip table (2 load-use stalls + 3 flushes; 11 if not taken), (b) hardware-improvement table (12 → 11 → 10 → 9 cycles), (c) software-solution discussion (no legal independent instruction in this snippet; loop hoisting 12 → 10).
- Pitfall: wrong-path instructions must be marked flushed; "resolved in MEM" in the basic pipeline.

### 4.9 Exceptions
- Exception vs interrupt classification table (I/O, syscall, overflow, undefined instruction, malfunction).
- EPC + Cause register (5-bit field, 10 = undefined, 12 = overflow); vectored addresses 0x8000 0000 / 0x8000 0180; single entry point 0x8000 0180.
- Pipelined handling as control hazard: IF.Flush / ID.Flush / EX.Flush; precise exception; EPC = PC + 4 (handler subtracts 4); Figure 5 (PC MUX + flush signals + EPC/Cause/entry point).
- Worked example: textbook Figure 4.67 trace (sub/and/or/add overflow; overflow detected in EX at C6; EPC ← 0x50; handler `sw $26,1000($0)` fetched C7; older instructions complete).
- Exam note: the four mark-earning facts; pitfall list.

### 4.10 Parallelism via Instructions
- ILP; deeper pipeline vs multiple issue; CPI < 1 / IPC = 1/CPI (4 GHz 4-way → 16 billion instr/s, 20 in flight).
- Static vs dynamic table; speculation (guess/check/rollback, buffered exceptions).
- Static two-issue MIPS: 64-bit pairs, extra ports/adders, load use latency; worked example: textbook loop (4 clocks/5 instrs, CPI 0.8; unrolled + renamed $t0–$t3, 14 instrs/8 clocks, CPI 0.57).
- Superscalar: three units (fetch/issue, functional units + reservation stations, commit + reorder buffer), out-of-order/in-order commit; three reasons for dynamic scheduling.
- Limits (dependences, aliasing, branches, cache misses) and the power-wall/multicore lesson.
- Exam note: how §4.10 appears (calculations/definitions; performance toolkit beyond pipelining).

### Exam focus
- 10-row map: 2009 Q2, 2009 Q3, 2009 Q4(a)/(b)–(c), 2011 Q4–Q7, 2014 Q4(a)–(d), 2016 Q1, 2017 Q1(a)–(b), Midterm 2026 P2 Q1, Midterm 2026 P2 Q2 → section + key deliverable.
- Key ideas: memorisable numbers/orders (9-bit word, ALU codes, forwarding codes, exception facts) and the pipeline counting recipe.
- Final pitfall: PCSrc derivation, load-use stalls, throughput vs latency / 4× cap.

## Diagrams (all original Typst, captioned, referenced from text)
1. **Figure 1** (4.3) — single-cycle datapath overview: PC → IM → Reg → ALUSrc MUX → ALU → DM → MemtoReg MUX chain, PC+4/branch adder/PCSrc row, control bar.
2. **Figure 2** (4.5) — five-stage pipeline with IF/ID, ID/EX, EX/MEM, MEM/WB registers and per-stage control groups.
3. **Figure 3** (4.7) — forwarding paths: two 3:1 EX MUXes with codes 00/10/01 and the forwarding unit's inputs/outputs/priority.
4. **Figure 4** (4.7) — hazard-control rules: load-use detection condition + stall actions (left); EX/MEM/otherwise forwarding conditions (right).
5. **Figure 5** (4.9) — exception handling: PC-source MUX with 0x8000 0180hex input, IF/ID/EX flush signals, EPC/Cause/OS entry panel.

## Worked examples (10)
1. Single-cycle control signals for lw/sw/beq/R-format with 9-bit words (4.4).
2. Decoding the exam input (290)₁₀ → R-format (4.4).
3. Time for three `lw`: single-cycle vs pipelined chip table (4.5).
4. Hazard-free five-instruction pipeline table (4.6).
5. Load-use stall table: 1 bubble, 9 cycles, CPI 2.25 (4.7).
6. Store-to-load comparison (lw→sw, sw→lw, lw→sw-address) (4.7).
7. 2009 Q4 full: baseline 12-cycle table + hardware table (11/10/9) + software discussion (4.8).
8. Scheduling fix: 13 → 11 cycles (4.7).
9. Exception in a pipelined computer (Figure 4.67 trace) (4.9).
10. Static two-issue loop schedule: CPI 0.8 unrolled → 0.57 (4.10).

(Forwarding-code walk for and/or/add/sw is covered as prose in §4.7 "Following one producer through the codes" rather than as a separate example.)

## Exam-note boxes (10)
4.3: 2017 Q1(a)–(b) shift-left-2; Midterm 2026 P2 Q1 one vs two memories; 2009 Q3 adjacent MUXes. 4.4: single-cycle performance; 2009 Q2 multi-cycle rationale. 4.5: pipeline-table conventions (2009 Q4, 2011 Q4–Q7, 2014 Q4). 4.6: control bits by stage (Midterm 2026 P2 Q2 extended). 4.7: hazard identification (2016 Q1, 2011 Q7, 2009 Q4(b)–(c)). 4.8: branch arithmetic/penalties. 4.9: exception question patterns. 4.10: multiple-issue calculation patterns.

## Weak spots / caveats
- **2009 Q3 (MUX figure)**: the exam's Figure 5.24 is from an older edition and could not be viewed; the guide gives the general merging strategy (series MUXes collapse; different destinations don't) but does not name the specific MUXes.
- **Multi-cycle**: not developed in the 5th-edition Chapter 4; the 4.4 treatment and the 2009 Q2 answer follow the lecture/exam convention (cycle counts like 3–5 per instruction are indicative, not textbook-cited).
- **Vectored address spacing**: the textbook's own sentence ("addresses are separated by 32 bytes") is arithmetically inconsistent with 0x8000 0000 vs 0x8000 0180; the guide states the two vector addresses and the single entry point but does not repeat the 32-bytes claim.
- **2009 Q4 assumptions**: baseline table assumes the standard load-use interlock plus predict-not-taken style flushing with branch resolved in MEM; part (b) "dynamic predictor" row assumes the loop branch is correctly predicted.
- **2016 Q1** asks students to write the program; the guide shows the identification/solution method and a representative hazard set, not a full model program.
- Page-count target 16–24 achieved at 24 via a slightly denser body type (9.6 pt body vs the template's 10.5 pt; callouts/tables keep template sizes); no shared-template files were modified.
