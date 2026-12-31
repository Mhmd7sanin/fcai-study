# Chapter 1 — Computer Abstractions and Technology: coverage notes

Companion to `data/study-guides/coa/pdfs/ch1-computer-abstractions.pdf` (22 A4 pages at last compile; source `scripts/study-guide-generation/typst/coa/ch1-computer-abstractions.typ`).
Heading order: `== 1.1 Introduction` … `== 1.11 Concluding Remarks`, ending `== Exam focus`. Content is grounded in the extracted 5th-edition Chapter 1 (`C:/Users/LOQ/AppData/Local/Temp/coa-txt/ch1-full.txt`, PDF pages 25–81; printed page = PDF page − 23), the Lecture 01–02 extracts, and the past-exam transcriptions (`data/extraction/coa/exam-transcriptions.md`). Template: `lib/guide.typ` (`guide-doc`, `definition`, `keypoint`, `example`, `exam-note`, `pitfall`, `source-note`, `diagram`, `data-table`, `code-block`).

## Section-by-section coverage

### 1.1 Introduction
- Classes of computing applications table: PC, server, supercomputer, embedded (what it is / who uses it, design emphasis). PMD/PostPC and cloud/WSC/SaaS extensions; keypoint that embedded is the largest class by units, and which class optimises response time vs throughput vs cost/power.
- Decimal vs binary prefixes (KB/KiB 10³ vs 2¹⁰, MB/MiB, GB/GiB, TB/TiB; bits Gb vs Gib); keypoint on unit conversion (byte = 8 bits, GHz, ps).
- Table 2: which layer determines what (algorithm → source-level statements & I/O; language/compiler/architecture → instructions per statement; processor & memory → speed of instructions; I/O → speed of I/O). Matrix–vector case study: ~200× overall from subword parallelism 3.8×, loop unrolling 2.3×, cache blocking 2.5×, OpenMP 14× (gains from layers, not clock rate alone).
- Source note §1.1, pp. 3–10.

### 1.2 Eight Great Ideas in Computer Architecture
- Numbered explanations of all eight ideas (design for Moore's Law — 18–24 months; abstraction; make the common case fast; parallelism; pipelining; prediction; hierarchy of memories; dependability via redundancy), each with the chapter where it returns.
- Keypoint linking the eight-idea checklist to concept-style finals (Final 2014 Q1, 2017 Q4: recognise the idea, name the mechanism, say which performance factor it improves).
- Source note §1.2, pp. 11–13. (The 8-row summary table present in early drafts was dropped in the length-trimming pass; the numbered list carries the same "where you meet it" pointers.)

### 1.3 Below Your Program
- System software vs application software; OS functions (I/O, storage/memory allocation, protected sharing) and compiler role.
- Binary/bit/instruction (16-bit `1000110010100000` illustrative pattern; MIPS instructions are 32 bits); assembler and compiler; high-level-language advantages (natural notation — Fortran/Cobol/Lisp; productivity; portability).
- **Figure 1**: translation ladder C (`swap(int v[], int k)`) → MIPS assembly (`multi`, `add`, `lw`, `sw`, `jr`) → binary machine code; dashed ISA interface band (instruction set, registers, memory access, I/O, calling conventions → ABI); hardware implementation box.
- Definition box: ISA (+ implementation); clock/function vs hardware analogy; ABI; example ISAs (x86, MIPS, ARM, SPARC, PowerPC).
- Keypoint: compiler targets the ISA, hardware implements the ISA.
- Exam note: the C → MIPS → machine-code ladder tested in Final 2014 Q2–Q3, 2016 Q3, 2017 Q2–Q3, Midterm 2026 Part 1 Q1–Q3; encoding rules deferred to Chapter 2.
- Source note §1.3, pp. 13–16.

### 1.4 Under the Covers
- Five classic components (input, output, memory, datapath, control; CPU = datapath + control). **Figure 2**: processor box (datapath "brawn" + control "brain"), ↕ instructions and data, Input → Memory → Output row.
- I/O showcase: LCD/active matrix/pixel/bit map/frame buffer, tablet resolutions 1024×768–2048×1536, 24 bits/pixel RGB, capacitive touch; iPad 2 teardown (A5 dual ARM @ 1 GHz + GPU, 512 MiB DRAM, 32 GB flash).
- Definition box: volatile vs nonvolatile, main (primary) vs secondary memory.
- SRAM/DRAM/flash/disk; **Figure 3**: memory hierarchy layers with 2012 textbook access times and $/GB. Table 3: memory technologies compared (volatility, access time, 2012 cost/GB, role, flash wear 100k–1M writes).
- Worked example: frame-buffer size and transmission time (Exercise 1.4): 1280×1024×24 bits = 3,932,160 B ≈ 3.75 MiB; 31,457,280 bits at 100 Mbit/s ≈ 0.3146 s.
- Networks: communication, resource sharing, nonlocal access; Ethernet LAN up to 1 km, 40 Gb/s (early 10 Mb/s); WAN fibre leased; 802.11 1–100 Mb/s; CMOS radios enabled the PostPC era.
- Source note §1.4, pp. 16–24; Exercise 1.4, p. 55.

### 1.5 Technologies for Building Processors and Memory
- Table 4: relative performance per unit cost (textbook Figure 1.10): 1951 vacuum tube 1; 1965 transistor 35; 1975 IC 900; 1995 VLSI 2.4 million; 2013 ULSI 250 billion.
- Transistor/IC/VLSI/ULSI/silicon/semiconductor; Moore's Law; DRAM capacity quadrupling ~every 3 years (≈60%/yr) for 20 years, >16,000× since 1977, slowing to doubling every 2–3 years.
- Manufacturing flow in prose (ingot 8–12 in dia × 12–24 in; wafers ≤0.1 in; 20–40 patterning steps; one transistor layer + 2–8 metal layers; wafer test, dice, bond, final test); defect, die, yield (17/20 = 85%); Core i7 300 mm wafer: 280 dies of 20.7 × 10.5 mm, 32 nm process.
- Definition box: cost per die = wafer cost/(dies per wafer × yield); dies per wafer ≈ wafer area/die area; yield = 1/(1 + defects per area × die area/2)²; why cost is nonlinear in area; volume-cost reasons plus "common wrong answers" (high volume not inherently less work or smaller).
- Worked example: yield nonlinearity (0.04 defects/cm²: 2 cm² → 92.5%, 4 cm² → 85.7%); cost per good die ($5,000 wafer: 280×0.85 = 238 → $21.01; 400×0.92 = 368 → $13.59, ≈35% cheaper).
- Keypoint: shrinking helps performance and cost (dual payoff of Moore's Law).
- Source note §1.5, pp. 24–28.

### 1.6 Performance
- Response time vs throughput; airplane analogy (Concorde 1350 mph, 747 470 passengers → 286,700 passenger·mph, DC-8 8720 mi); faster processor improves both, extra processors improve throughput only; queueing link; Performance = 1/Execution time; n-times-faster relation with 10 s vs 15 s = 1.5× example.
- Elapsed time vs CPU time (user + system); clock cycle/period T and clock rate f; CPU time = cycles × cycle time = cycles/clock rate; cycle-count vs cycle-time trade-off.
- Worked example: clock-rate target (10 s on 2 GHz → 20×10⁹ cycles; ×1.2 → 24×10⁹ cycles; ÷6 s = 4 GHz; twice the clock, 20% more cycles, 40% less time).
- CPI: definition, instruction classes, Σ CPIᵢCᵢ, average CPI, dynamic vs static instruction count, same-ISA comparison; derivation of the classic CPU performance equation; Big Picture unit-cancellation form; "only the product — execution time — is reliable".
- Table 5: components of performance and units (textbook Figure 1.15). Table 6: what each component affects (algorithm; language; compiler; ISA → instruction count, CPI, clock rate).
- Worked example: performance equation (A: 250 ps, CPI 2.0 → 500I ps; B: 500 ps, CPI 1.2 → 600I ps; A is 1.2× faster).
- Measurement prose (profilers/simulators/counters; IC depends on architecture, CPI on implementation/mix); IPC = 1/CPI (CPI can be < 1); Turbo mode ≈ +10%.
- Worked example: two code sequences (seq 1: 5 instr, 10 cycles, CPI 2.0; seq 2: 6 instr, 9 cycles, CPI 1.5 → seq 2 faster).
- Worked example: new compiler (15 s × 0.6 × 1.1 = 9.9 s, 1.52×; dividing by 1.1 = 8.2 s is wrong).
- Pitfall box: "40% fewer instructions ≠ 40% less time" unless clock and CPI stay fixed.
- Exam note: Final 2013 Q3 formula completion with units — E_s = I × CPI × CT; E_c = I × CPI; P_s = (1/CPI) × CR (inline 3-row table with dimensional analysis).
- Worked example: Final 2017 Q3 = Exercise 1.5 — P1 (3 GHz, CPI 1.5), P2 (2.5 GHz, CPI 1.0), P3 (4 GHz, CPI 2.2): (a) instr/s 2.0 / 2.5 / 1.818 ×10⁹ (P2 fastest, P3 slowest); (b) in 10 s: cycles 30 / 25 / 40 ×10⁹, instructions 20 / 25 / 18.18 ×10⁹; (c) clock × 12/7 → 5.14 / 4.29 / 6.86 GHz. Inline tables.
- Worked example: Midterm 2026 Part 1 Q4 — 20 s → 16.8 s with 40% fewer instructions: 0.84 = 0.6 × CPI ratio → CPI +40%; net speedup 1.19× vs 1.67× if CPI were fixed; reasons CPI can rise.
- Exam note: 2017 Q3 pattern + Midterm ratio trick ("fewer instructions but not proportionally less time ⇒ suspect a CPI change").
- **Supplementary subsection** `=== Supplementary: Amdahl's law and parallel speedup` (clearly marked "Supplementary (beyond §1.6)" block): S = 1/((1 − f) + f/n); T_new = T_old((1 − f) + f/n); S_max = 1/(1 − f); percent speedup (S − 1)×100% vs time saved (1 − 1/S)×100% ≤ f×100%.
- Worked example: Final 2009 Q1 — f = 0.4, p = 1024 → S = 1/0.6003906 ≈ 1.6656 (≈1.67×, ≈66.6% speedup, 5 h → 3.00 h); ceiling 1.667×; note that "percent speedup" can be read as 40% time saved.
- Worked example: Final 2013 Q1(a–c) + Q2 — (a) 1.66612× vs ceiling 1.66667×; (b) 4096 procs → 1.66640× (+0.02%); (c) f = 0.6, p = 2048 → 2.49817× vs ceiling 2.5×; Q2: 90% FP 1000× faster for 100× price → S = 1/(0.1 + 0.9/1000) = 9.91×, ceiling 10×, not worth the price.
- Exam note: Amdahl answer method (show serial term, substitute, simplify, finish with limit) and three traps (S = p; f vs 1 − f; ignoring price in 2013 Q2).
- Source note §1.6, pp. 28–40; textbook examples pp. 31, 34–37, 40; Exercise 1.5 p. 55; Amdahl material §1.10 pp. 49–50.

### 1.7 The Power Wall
- Intel x86 clock/power flattening (textbook Figure 1.16, 80286 1982 → Core i5 Ivy Bridge 2012); power wall as the reason for multicore.
- Joule vs watt; energy as the critical resource in PMDs and WSCs. Definition box: CMOS dynamic energy (E = CV² per pulse, ½CV² per transition) and P = ½CV² × frequency switched.
- Voltage-squared lever: 1000× clock vs 30× power over 25 years; voltage 5 V → 1 V (~15% per generation, 20 years); (1/5)² = 1/25; 1000/25 = 40 (right order of magnitude).
- Worked example: simpler processor — 0.85 C × 0.85 V × 0.85 f → 0.85⁴ ≈ 0.522 (about half power).
- Leakage (~40% of server-chip power), power delivery (hundreds of pins, multiple metal layers), heat removal (>100 W servers; 300 W too costly), cooling devices and idle-unit turn-off; causal chain to multicore.
- Source note §1.7, pp. 40–42.

### 1.8 The Sea Change: The Switch from Uniprocessors to Multiprocessors
- Three eras (textbook Figure 1.17, SPECint vs VAX-11/780): pre-mid-1980s ~25%/yr; mid-1980s–2002 ~52%/yr (≈7× better than the 25% trend); since 2002 slowdown (text: 1.5 → 1.2 per year; caption ≈22%/yr) due to power, ILP, memory latency.
- Multicore since 2006 ("cores", quadcore); throughput vs single-program response time; "free lunch is over"; ILP hidden behind abstraction vs explicit parallel programming as the "third rail".
- Why explicit parallel programming is hard: performance programming by definition; load balancing (eight-reporter analogy); communication and synchronisation overhead (serial fraction, Amdahl logic).
- Table 7: ILP vs multicore comparison (who finds parallelism, programmer visibility, mechanisms, what improves, main limit).
- Prose map of later-chapter threads (§2.11, §3.6, §4.10, §5.10, §5.11, Chapter 6, Appendix C); OpenMP adds 14× in the running matrix–vector example.
- Keypoint: since 2006, clock rates are flat; gains come from cores, so software must expose parallelism.
- Exam note: locality/programming-concept questions (Final 2014 Q1, 2016 Q3, 2017 Q4) sit on the hardware/software boundary; model answer in Exam focus.
- Source note §1.8, pp. 43–46; ILP/multicore comparison also draws on Lecture 02.

### 1.9 Real Stuff: Benchmarking the Intel Core i7
- Workload vs benchmark; "make the common case fast" requires measuring what is common.
- Definition box: SPEC (1989); SPEC CPU2006 (12 CINT2006 + 17 CFP2006); SPECratio = reference time / measured time; geometric-mean summary.
- SPEC CPU2006 composition; textbook Figure 1.18 (Core i7 920 @ 2.66 GHz, cycle time 0.376 ns); CPI varies >5× across programs; geometric-mean SPECratio 25.7.
- Geometric mean explanation (reference-independent, unlike arithmetic mean of normalised times); worked example: SPECratios 4.0 and 5.0 → GM 4.47 (total-time ratio 4.29 and arithmetic mean 4.5 are not the SPEC summary).
- SPECpower_ssj2008: ssj_ops at 0–100% in 10% steps; dual-socket 2.66 GHz Xeon X5650 (16 GB DRAM, 100 GB SSD). Table 8 selected rows: 100% 865,618 / 258 W; 50% 436,757 / 170 W; 10% 86,784 / 121 W; idle 0 / 80 W; sums 4,787,166 / 1,922.
- Ratio-of-sums formula → 4,787,166 / 1,922 ≈ 2,490 ssj_ops per watt (matches textbook).
- Worked example: reading the SPECpower table (sums; at 10% load = 10.0% of peak throughput but 121/258 ≈ 47% of peak power → not energy-proportional, link to §1.10).
- Source note §1.9, pp. 46–49; SPECpower formula and Figure 1.19 values pp. 48–49.

### 1.10 Fallacies and Pitfalls
- Fallacy vs pitfall definitions.
- Pitfall: expecting proportional improvement from improving one aspect; Definition box: Amdahl's Law (T_after = T_affected/n + T_unaffected).
- Textbook multiply example (100 s program, 80 s in multiply, target 5× = 20 s → 20 = 80/n + 20 ⇒ 80/n = 0; no finite n; ceiling 5×); inline table: 1×/2×/4×/10×/∞ → 100/60/40/28/20 s and 1.00/1.67/2.50/3.57/5.00×; link to §1.6 supplementary formula (n = p) and Chapter 6.
- Fallacy: low-utilisation computers use little power (Google WSC 10–50% utilisation most of the time, 100% <1%; best 2012 SPECpower 33% of peak at 10% load; Xeon server 47% at 10% load; leakage; Barroso & Hölzle energy-proportional computing).
- Fallacy: performance and energy efficiency are unrelated (energy = power × time; shorter runtime saves energy elsewhere).
- Pitfall: using a subset of the performance equation — MIPS = IC/(T × 10⁶) = clock rate/(CPI × 10⁶); three problems (ignores instruction capability/ISA; varies by program — CPI 5× on Core i7; can move opposite to performance); MFLOPS same.
- Worked example: higher MIPS but slower (textbook Check Yourself p. 51: A: 10B instr, 4 GHz, CPI 1.0 → 4000 MIPS, 2.5 s; B: 8B instr, 4 GHz, CPI 1.1 → 3636 MIPS, 2.2 s; B faster by 2.5/2.2 ≈ 1.14×).
- Table 9: fallacies and pitfalls at a glance (claim / why wrong / correct tool).
- Keypoint: three tests for a performance metric (accounts for all three factors; consistent across programs/ISAs; moves with execution time).
- Source note §1.10, pp. 49–52.

### 1.11 Concluding Remarks
- Five messages: abstraction is fundamental (ISA constancy enables many implementations; downside: fixed interface can preclude interface-changing innovation); time is the only unimpeachable measure (unit-cancellation equation); silicon/Moore's Law drive technology but ideas drive price/performance (parallelism + locality via caches); energy efficiency replaced die area as the most critical resource → multicore → parallel programming; design balances cost, performance, energy, dependability, cost of ownership, scalability.
- Road map: five classic components mapped to chapters (datapath Ch 3/4/6/App C; control Ch 4/6/App C; memory Ch 5; input Ch 5/6; output Ch 5/6); Ch 2/App A ISA; Ch 3 arithmetic; Ch 4 processors/ILP; Ch 5 memory hierarchy; Ch 6 multicore; App B logic; App C GPUs.
- §1.12 Historical Perspective (mostly online, p. 54) and §1.13 Exercises (p. 54; Exercises 1.4, 1.5, 1.10–1.13 recommended; Exercise 1.5 is the source of Final 2017 Q3).
- Keypoint: Chapter 1 in one sentence (execution time is the only reliable metric; product of IC, CPI, cycle time; since the power wall the levers are parallelism, locality/memory hierarchy, energy efficiency).
- Source note §1.11, pp. 52–54; §1.12–§1.13, p. 54; Exercise 1.5, p. 55.

### Exam focus
- Intro: open-book, two-hour finals, essay "explain/justify" + numerical; four recurring Chapter 1 patterns.
- Table 10: 10-row historical exam map — Final 2009 Q1, 2013 Q1, 2013 Q2, 2013 Q3, 2017 Q3, Midterm 2026 Part 1 Q4, 2014 Q1, 2016 Q3, 2017 Q4, 2009 Q6 — with what is asked, where it is covered, key answer/numbers.
- Model answer: locality program (2014 Q1, 2016 Q3, 2017 Q4): two C code blocks (`sum_rows` row-major vs `sum_cols` column-major, N = 1024; `hot[256]` temporal-locality loop); explanation checklist (state C; spatial locality and 8192-byte stride; temporal locality of accumulator, indices, loop, hot array; effect via cache misses and CPI; 2016 Q3 MIPS translation + field encoding; 2017 Q4 second concept).
- Checklist: six steps for Chapter 1 numerical questions (symbolic formula with units; knowns/convert; unit cancellation; interpret speedup vs percent vs time saved; limit/counterfactual checks; name the bottleneck for "justify").
- Keypoint: formula sheet in a two-column inline table (Performance/Speedup, CPU time, CPI, MIPS, SPECratio, ssj_ops/W; Amdahl, dynamic power, yield, cost/die, GM, unit reminders).
- Closing paragraph: 2009/2013/2017/Midterm 2026 pattern — know the performance equation in all forms, respect serial/unaffected fractions, explain why a number changed.

## Diagrams (all original Typst, captioned, referenced from text)
1. **Figure 1** (§1.3) — translation ladder: C `swap` → (compiler) MIPS assembly (`multi`, `add`, `lw`, `sw`, `jr`) → (assembler) binary machine language; dashed ISA/ABI band; hardware implementation box.
2. **Figure 2** (§1.4) — five classic components: processor (datapath + control) above, "↕ instructions and data", Input → Memory → Output row with device examples.
3. **Figure 3** (§1.4) — memory hierarchy: nested-width boxes Cache (SRAM) → Main memory (DRAM) → Flash → Magnetic disk, with 2012 access-time and $/GB annotations on the right.

## Captioned tables (10)
1. Table 1 (§1.1) — classes of computers.
2. Table 2 (§1.1) — how hardware/software components affect performance.
3. Table 3 (§1.4) — memory technologies compared.
4. Table 4 (§1.5) — relative performance per unit cost over time (textbook Figure 1.10).
5. Table 5 (§1.6) — components of performance and their units (textbook Figure 1.15).
6. Table 6 (§1.6) — what each hardware/software component affects in the performance equation.
7. Table 7 (§1.8) — ILP versus multicore parallelism.
8. Table 8 (§1.9) — SPECpower_ssj2008 selected rows (textbook Figure 1.19).
9. Table 9 (§1.10) — fallacies and pitfalls at a glance.
10. Table 10 (Exam focus) — historical exam questions with answer outlines.

Unnumbered inline tables (8): code-sequence counts (§1.6); Final 2013 Q3 blanks (§1.6 exam note); 2017 Q3 instr/s and cycles/instructions (§1.6); 2013 Q1 cases (§1.6); Amdahl multiply speedup (§1.10); MIPS comparison (§1.10); formula sheet (§Exam focus); plus the worked-example data tables share the `data-table` style.

## Worked examples (14 `#example` boxes + 1 embedded textbook example)
1. Frame-buffer size and transmission time (Exercise 1.4) — §1.4.
2. Yield, die area, and cost per good die — §1.5.
3. Improving performance by choosing a clock rate (textbook p. 34) — §1.6.
4. Using the performance equation (textbook pp. 35–36) — §1.6.
5. Comparing two code sequences (textbook p. 37) — §1.6.
6. A new compiler: fewer instructions, higher CPI (Check Yourself, p. 40) — §1.6.
7. Three processors P1, P2, P3 (Final 2017 Q3; Exercise 1.5) — §1.6.
8. Midterm 2026 Part 1 Q4 — 20 s → 16.8 s puzzle — §1.6.
9. Final 2009 Q1 — Blue Gene, 1024 processors, 40% parallel — §1.6.
10. Final 2013 Q1 (a–c) and Q2 — limits, extra processors, pricey FP unit — §1.6.
11. Relative power of a simpler, slower-clocked processor (textbook pp. 41–42) — §1.7.
12. SPECratio and geometric mean — §1.9.
13. Reading the SPECpower table — §1.9.
14. Higher MIPS but slower (Check Yourself, p. 51) — §1.10.

(Embedded textbook Amdahl example — 100 s program, 80 s multiply, 5× target — is prose + inline table in §1.10, not an `#example` box. The §1.6 supplementary Amdahl box also carries no example label but frames the 2009/2013 worked examples.)

## Exam-note boxes (5)
- §1.3: C → MIPS → machine-code ladder tested in 2014 Q2–Q3, 2016 Q3, 2017 Q2–Q3, Midterm 2026 Part 1 Q1–Q3.
- §1.6: Final 2013 Q3 formula completion with units and inline derivation table.
- §1.6: 2017 Q3 (Exercise 1.5) and Midterm 2026 Part 1 Q4 ratio trick.
- §1.6 (supplementary): how to write Amdahl answers and the three classic traps (2009 Q1, 2013 Q1–Q2).
- §1.8: locality/programming-concept essays (2014 Q1, 2016 Q3, 2017 Q4) → model answer in Exam focus.

## Other template components
- **Definitions (6):** ISA (§1.3); volatile vs nonvolatile memory (§1.4); cost, dies per wafer, yield (§1.5); dynamic energy and power in CMOS (§1.7); workload, benchmark, SPECratio (§1.9); Amdahl's Law — textbook §1.10 (§1.10).
- **Keypoint boxes (9):** §1.1 ×2; §1.2; §1.3; §1.5; §1.8; §1.10; §1.11; Exam focus formula sheet.
- **Pitfall box (1):** §1.6 — "40% fewer instructions ≠ 40% less time".
- **Source notes (11):** one per section, citing only textbook printed pages verified from the TOC/extracted text.

## Verification
- Compiled with Typst 0.15.1, zero errors; `pdfinfo` reports 22 A4 pages; rendered with `pdftoppm` and visually checked cover, TOC, diagram/table pages, worked-example pages, Exam focus and formula sheet.
- No shared-template files were modified; the source is the only Typst file changed for this chapter.
- Page numbers in source notes are the textbook's printed pages (PDF page = printed page + 23); no guide page numbers are cited in the text, so nothing is fabricated.

## Weak spots / caveats
- **Length vs target:** 22 A4 pages, slightly over the 14–20 target. Kept there by trimming prose and tightening body typography to 10 pt / leading 0.65em / spacing 0.88em (template defaults 10.5 pt / 0.72em / 1.02em); callouts and tables keep template sizes. Three original diagrams (IC manufacturing flow, CPU-performance-equation factor fan-out, power-wall causal chain) were removed during the trim and their content folded into prose/tables; the 3 diagrams kept match the 2–3 brief.
- **PDF/source sync:** the 22-page PDF was compiled before the final prose-tightening edits in §1.6 and §1.8–§1.9 in the `.typ` source (10 small trims: airplane analogy, elapsed/clock prose, measurement paragraph, compiler example, programmer/parallel-programming bullets, chapter list, SPEC/geometric-mean, SPECpower intro/example). Recompile once before publishing so the PDF matches the source (the page count will drop slightly).
- **Stale table cross-references (source and PDF):** after the §1.2 eight-ideas table was removed, three references were not renumbered: §1.10 "the Xeon server in Table 9" should be **Table 8** (SPECpower); Exam focus intro "Table 11 maps every historical…" should be **Table 10**; the 2013 Q3 row of the exam map "Tables 6–7" should be **Tables 5–6**. All captions themselves are numbered correctly (1–10) and Figure references 1–3 are correct.
- **Supplementary Amdahl material:** §1.6's parallel-speedup subsection is beyond the §1.6 textbook text; the textbook states general Amdahl's Law in §1.10 (pp. 49–50) and the parallel-processor version in Chapter 6. The guide labels the box "Supplementary (beyond §1.6)" and grounds it in §1.10.
- **Locality vocabulary:** temporal/spatial locality is formally Chapter 5; Chapter 1 only introduces the memory hierarchy. The Exam focus model answer bridges ahead to caches and CPI (text says so explicitly), because Finals 2014 Q1 / 2016 Q3 / 2017 Q4 ask for a C program before caches are taught. The 2016 Q3 MIPS translation and 2017 Q4 second-concept suggestions are pointers, not full solutions (Chapter 2 material).
- **§1.12 and §1.13:** Historical Perspective (mostly online) and the Exercises are only referenced in §1.11 prose, not given headings, because the required heading list stops at §1.11 + Exam focus.
- **2009 Q1 wording:** "maximum percentage of speedup" is ambiguous; the guide reports the speedup factor (1.67×), the percentage speedup (66.6%), and the time saved (40%) together, with a note explaining the ambiguity.
- **2013 Q2** requires the price argument, not just the speedup ceiling; this is stated in the worked example and exam note.
- **2013 Q3 symbol table** uses the exam's symbol names ($E_c, E_s, P_s, \text{CT}, \text{CR}, I, \text{CPI}$) and derives the three answers by dimensional analysis; students should adapt to the exact symbol list on the paper.
- **2012-era figures** (memory costs/access times, Core i7 920 SPECresults, Xeon X5650 SPECpower) are the 5th-edition textbook's values and are labelled as such; they are not current hardware data.
