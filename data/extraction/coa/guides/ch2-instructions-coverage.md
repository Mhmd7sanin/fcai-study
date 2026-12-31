# Chapter 2 Coverage Notes — Instructions: Language of the Computer

- **Course:** CS331 Computer Architecture and Organization (COA)
- **Source textbook:** Patterson & Hennessy, *Computer Organization and Design*, 5th ed., Chapter 2.
  - Printed pp. 62–144 (PDF pp. 83–167; printed page = PDF page − 23).
  - §§2.8–2.9 = printed pp. 96–111 = PDF pp. 119–134, **excluded** from CS331 scope.
- **Deliverables:**
  - Typst source: `scripts/study-guide-generation/typst/coa/ch2-instructions.typ`
  - Compiled PDF: `data/study-guides/coa/pdfs/ch2-instructions.pdf` — **22 A4 pages** (cover p. 1, contents p. 2, explanatory material pp. 3–22 = 20 pages); compiled with Typst 0.15.1, zero errors.
  - Coverage notes: this file.

## Headings and PDF pages

| Heading | PDF page |
|---|---|
| 2.1 Introduction | 3 |
| 2.2 Operations of the Computer Hardware | 3 |
| 2.3 Operands of the Computer Hardware | 4 |
| 2.4 Signed and Unsigned Numbers | 7 |
| 2.5 Representing Instructions in the Computer | 8 |
| 2.6 Logical Operations | 11 |
| 2.7 Instructions for Making Decisions | 12 |
| 2.10 MIPS Addressing for 32-Bit Immediates and Addresses | 14 |
| 2.11 Parallelism and Instructions: Synchronization | 16 |
| 2.12 Translating and Starting a Program | 17 |
| 2.13 A C Sort Example to Put It All Together | 19 |
| 2.14 Arrays versus Pointers | 20 |
| Exam focus | 21 |

## Global inventory

| Element | Count | Notes |
|---|---|---|
| Vector diagrams (numbered Figures) | 4 | pp. 6, 9, 13, 17; each has a caption and an in-text reference |
| Data tables | 13 | including comparison tables for R/I/J, load/store vs register-register, and arrays vs pointers |
| Worked-example boxes (`#example`) | 10 | exact list below |
| Inline code walkthroughs (unboxed) | 6 | atomic exchange (2.11); swap, sort prologue, sort inner loop (2.13); clear1, clear2 (2.14) |
| Definitions | 5 | 2.1 ×1, 2.3 ×2, 2.4 ×1, 2.5 ×1 |
| Key points | 2 | 2.1, 2.4 |
| Exam-note boxes | 9 | 8 exam-specific + 1 scope note (§2.1) |
| Pitfalls | 7 | 2.2, 2.3, 2.4, 2.5, 2.6, 2.7, 2.10 |
| Source notes | 2 | 2.1 (chapter-wide source note), 2.13 (2.10–2.13 source note) |

## Section-by-section coverage

### 2.1 Introduction (p. 3)

- **Explanation:** instruction set definition; MIPS as the running ISA; one-line context for ARMv7, x86 and ARMv8; stored-program concept; preview of the three design principles (simplicity favors regularity; smaller is faster; good design demands good compromises).
- **Boxes:** Definition (*Instruction set*); Key point (stored-program concept); exam note on numbered registers (`$9`, `$12`) in exam questions; exam note stating the 2.8/2.9 scope exclusion (`jal`/`jr`, stack frames, syscalls flagged when used in examples); chapter-wide source note.
- **Weak spots:** no diagram, table or worked example in this section; ISA history/competitors limited to a single sentence.

### 2.2 Operations of the Computer Hardware (pp. 3–4)

- **Explanation:** exactly three operands and one operation per instruction; comments; compiler temporaries; Design Principle 1; C expressions decomposed into single-operation instructions.
- **Worked example (§, p. 3):** *Compiling C assignments into MIPS* — `a = b + c; d = a - e;` and `f = (g + h) - (i + j)` with two temporary registers.
- **Pitfall:** one instruction per line; show temporaries explicitly.
- **Weak spots:** no coverage of arithmetic overflow exceptions here; no `addu`/`addiu` distinction (only mentioned implicitly via unsigned material later).

### 2.3 Operands of the Computer Hardware (pp. 4–6)

- **Explanation:** 32 registers × 32 bits; word definition; "smaller is faster"; register conventions (`$s0`–`$s7`, `$t0`–`$t7`, `$zero`, `$at`); register-register compiled example; load/store data transfer; base + displacement; byte addressing, word alignment, big-endian note; spilling; constant/immediate operands (`addi`, `move` as add with `$zero`); "make the common case fast".
- **Diagram:** **Figure 1** (p. 6) — memory-address computation for `lw $t0, 32($s3)` (I-format field-row → base + sign-extended offset → aligned word strip → load). Placed after the worked example and pitfall to avoid a half-empty page; referenced in text via `@fig-memaddr`.
- **Table:** load/store data transfer vs register-register arithmetic.
- **Worked example (§, p. 5):** *Compiling C when an operand lives in memory* — `g = h + A[8]` and `A[12] = h + A[8]` with byte offsets 32 and 48.
- **Other boxes:** Definitions *Word* and *Data transfer instruction*; Pitfall (factor-of-4 scaling and alignment); exam note tying to 2011 Q1, 2017 Q2 and 2026 midterm part 1 Q1(a) (third element = byte offset 8; `lw $t0, 8($9)` / `add $t0, $t0, $12` / `sw $t0, 8($9)`).
- **Weak spots:** endianness is defined but has no worked byte-order example; the full register map is in §2.5, not repeated here.

### 2.4 Signed and Unsigned Numbers (pp. 7–8)

- **Explanation:** bit numbering 0–31; unsigned range 0…2^32 − 1; drawbacks of sign-and-magnitude; two's complement definition, range, negation by invert-and-add-1; comparison table (unsigned, sign-and-magnitude, one's complement, two's complement); biased notation in one sentence; asymmetry at −2^31 / overflow; sign extension; `lb` vs `lbu`.
- **Definition:** *Two's complement* (with weighted-bit formula).
- **Table:** representation comparison (range, zeros, sign test).
- **Worked example (§, p. 8):** *Two's complement conversions and sign extension* — (a) binary → −4; (b) −13 → `0xFFFFFFF3`; (c) 16-bit ±2 sign extension; (d) same bits as signed −1 vs unsigned 4,294,967,295.
- **Other boxes:** Pitfall (sign vs zero extension, 16-bit range); Key point (negate, widen, sign test).
- **Weak spots:** overflow is described qualitatively only — no signed-addition overflow example; `slt`/`sltu` interpretation deferred to §2.7; biased notation covered in one sentence.

### 2.5 Representing Instructions in the Computer (pp. 8–11)

- **Explanation:** machine language/machine code/assembly/hex; instruction format definition; register name→number map; R-format fields (`op`, `rs`, `rt`, `rd`, `shamt`, `funct`); `add $t0, $s1, $s2` field split; I-format and Design Principle 3 ("good design demands good compromises"); J-format; stored-program reminder.
- **Diagram:** **Figure 2** (p. 9) — R/I/J field layouts built with `field-row`; captioned; referenced in text via `@fig-formats`.
- **Tables (5):** register map; `add $t0, $s1, $s2` decimal/binary fields; R/I/J format comparison; reference encoding table (19 instructions: add, sub, and, or, slt, sltu, sll, srl, addi, slti, sltiu, andi, ori, lui, lw, sw, beq, bne, j); `lw $t0, 4($t1)` decimal/binary fields.
- **Worked examples (2):**
  1. *Encoding `lw $t0, 4($t1)` — the exact field-splitting method* (template → register numbers → opcode/offset → decimal fields → binary widths 6/5/5/16 → concatenate → hex `0x8D280004`).
  2. *Encoding an R-format instruction and decoding one* — `add $t0, $s1, $s2` → `0x02324020`; decode `0x00AF8020` (textbook p. 118) → `add $s0, $a1, $t7`.
- **Other boxes:** exam note on decimal/binary machine-code questions (2009 Q5(b)–(c), 2011 Q2–Q3, 2013 Q4, 2014 Q3, 2016 Q3, 2026 midterm part 1 Q3) with 2013 Q4 `lw $V0, 4($V1)` = `0x8C620004`; Pitfall (four common field-splitting errors; `rt` role in `lw` vs `sw`/`beq`/`bne`; sign vs zero extension).
- **Weak spots:** reference table is selective — it omits `nor`/`xor` opcodes, `jal`/`jr`/`jalr`, and rarer instructions; the textbook's full encoding map (Figure 2.5) is not reproduced; no J-format decoding example in this section (the J-format encoding example is in §2.10).

### 2.6 Logical Operations (p. 11)

- **Explanation:** `sll`/`srl` with `shamt` and zero fill; shifting as multiply/divide by powers of two; `sll` by 2 as array-index scaling; bitwise AND/OR/NOR; masks; NOT as `nor` with `$zero`; no immediate NOR; `andi`/`ori` zero-extend.
- **Table:** logical operations (C operator, Java operator, MIPS instruction, meaning).
- **Worked example (§, p. 11):** *Logical operations worked on bit patterns* — AND/OR/NOR on `0x00003C00` and `0x00000DC0`; encoding `sll $t2, $s0, 4` as fields `0 | 0 | 16 | 10 | 4 | 0`.
- **Pitfall:** `sll`/`srl` are R-format with `shamt`, not immediates; `sll` (funct 0) vs `add` (funct 32).
- **Weak spots:** `xor` is not taught (the textbook only lists it in the full MIPS instruction set); no C bit-field extraction example; `nor` is not given an opcode/funct row in the §2.5 table.

### 2.7 Instructions for Making Decisions (pp. 12–14)

- **Explanation:** `beq`, `bne`, unconditional `j`; if-then-else compiled by testing the opposite condition; `while` loop translation; basic blocks; `slt`/`slti`; signed `slt`/`slti` vs unsigned `sltu`/`sltiu` with `0xFFFFFFFF` vs 1 example; unsigned bounds-check shortcut; `blt`/`bgt`/`ble`/`bge` as pseudoinstructions; `switch` jump-address table and `jr` mention.
- **Diagram:** **Figure 3** (p. 13) — control flow of the exam loop `for (i = 0; i < n; i++) z[i] = z[i + 1];` (init → test at `Loop` with `slt` + `beq` exit → body → update → `j Loop` back edge); captioned; referenced in text via `@fig-loop`.
- **Worked example (§, p. 13):** *Exam-style translation: `for (i = 0; i < n; i++) z[i] = z[i + 1];`* — register map (`$s0`=i, `$s1`=n, `$s2`=base of z), nine-instruction loop, explanation of `slt`+`beq`, scaling and +4 offset, and `move` pseudoinstruction expansion for encoding.
- **Pitfall:** three loop-translation mistakes (wrong branch direction, missing label/`j Loop`, unscaled index) plus zero-trip check.
- **Exam note:** "Translating C loops into MIPS" — 2011 Q1, 2016 Q3, 2017 Q2(a), 2026 midterm part 1 Q1; four-part loop template; 2014 Q2 procedure-calling part flagged as §2.8 (outside scope).
- **Weak spots:** `jr` and jump address tables only one sentence each; individual expansions of `bgt`/`ble`/`bge` not listed; no branch delay-slot discussion.

### 2.10 MIPS Addressing for 32-Bit Immediates and Addresses (pp. 14–16)

- **Explanation:** `lui` (opcode 15) + `ori` for 32-bit constants and role of `$at`; PC-relative branch formula `(PC + 4) + offset × 4`, word offset range ±2^15 words (≈ ±128 KB); pseudodirect J-format (26-bit word address; upper 4 bits from `PC + 4`; 256 MB region caveat, textbook p. 114); far-branch expansion (`bne` + `j`); five addressing modes; decoding recap (R/I/J formats, reference to `0x00AF8020` from §2.5).
- **Tables (2):** textbook while-loop encoding table (addresses 80000–80020, instructions, decimal fields, 32-bit hex); five MIPS addressing modes.
- **Worked examples (2):**
  1. *Loading the 32-bit constant `0x003D0900` into `$s0`* — `lui $s0, 61` = `0x3C10003D`, `ori $s0, $s0, 2304` = `0x36100900`; comparison with `lui $t0, 255` = `0x3C0800FF`; `$at` note.
  2. *Encoding the textbook while-loop: branch offset and jump target* — six-instruction loop at 80000; `bne $t0, $s5, Exit` offset `(80024 − 80016)/4 = 2` → `0x15150002`; `j Loop` field 20000 → `0x08004E20`; full address recovery via concatenation.
- **Exam note:** 2017 Q1(a)–(b) — why a shift-left-2 sits after the sign-extended branch offset, why it is needed (word offset → byte address), and the alternative (byte offset stored directly, losing low zero bits / needing extra bits for the same reach).
- **Pitfall:** compute branch offsets from `PC + 4` and divide by 4; divide jump targets by 4; do not confuse `lui` (15) with `ori` (13).
- **Weak spots:** no separate I- or J-format decode example; 256 MB region boundary and loader/linker caveat are brief; `jal` patching appears only in the §2.12 linking example.

### 2.11 Parallelism and Instructions: Synchronization (pp. 16–17)

- **Explanation:** multicore shared-memory data races; synchronization and mutual exclusion; atomic read-modify-write; MIPS `ll` (load linked) and `sc` (store conditional: stores and returns 1 on success, 0 on failure); retry loop; failure on intervening store or context switch; keep `ll`–`sc` interval short and register-register only; compare-and-swap / fetch-and-increment only named.
- **Inline code walkthrough:** atomic exchange of 1 with memory at `$s1` (`again: addi $t0,$zero,1` / `ll $t1,0($s1)` / `sc $t0,0($s1)` / `beq $t0,$zero,again` / `add $s4,$zero,$t1`).
- **Exam note:** 2026 midterm part 1 Q1(b) — multicore vs multi-process framing: update instructions unchanged; reason for synchronization differs (true parallelism vs context-switch interleaving).
- **Weak spots:** no diagram, table, or boxed worked example; no lock/spinlock implementation built from `ll`/`sc`; compare-and-swap/fetch-and-increment only named; no cache-coherence or memory-model detail.

### 2.12 Translating and Starting a Program (pp. 17–19)

- **Explanation:** four logical steps (compiler → assembler → linker → loader); combined steps in real systems; compiler role; assembler role (labels, symbol table, pseudoinstructions); six pieces of an object file (header, text, static data, relocation information, symbol table, debugging information); linker's three tasks; loader's six UNIX steps; statically linked vs dynamically linked libraries and lazy procedure linkage; Java bytecode, JVM, JIT compiler, portability vs ~10× interpretive slowdown, JIT results.
- **Diagram:** **Figure 4** (p.17) — translation hierarchy compiler → assembler → linker → loader with tool chips and artifacts (`prog.c`/`prog.s`, `prog.o`, `a.out`, program in memory); captioned; referenced in text via `@fig-pipeline`.
- **Table:** pseudoinstruction expansions (`move`, `blt`, far `beq`, `li` 32-bit constant).
- **Worked example (§, p. 19):** *Linking two modules: placement and patching* — A text `0x00400000` (size `0x100`) → B text `0x00400100`; A data `0x10000000` (size `0x20`) → B data `0x10000020`; `$gp = 0x10008000`; `lw $a0, 0x8000($gp)` and `sw $a1, 0x8020($gp)` with sign-extended negative offset; `jal 0x00400100` field `0x00100040`.
- **Weak spots:** object-file layout is a bullet list, not a diagram; DLL lazy-linkage indirect-jump mechanism described in prose rather than the textbook's figure; Java bytecode/JVM details deferred to textbook §2.15 (out of scope); `jal` appears only as an encoding example (procedure-call mechanics out of scope).

### 2.13 A C Sort Example to Put It All Together (pp. 19–20)

- **Explanation:** `swap` and `sort` C code; three compiler tasks (register allocation, body generation, preserving registers); `swap` MIPS (`sll`, `add`, `lw`/`sw` at offsets 0 and 4, `jr $ra`); `sort` register plan (`$s0`=i, `$s1`=j, `$s2`=v, `$s3`=n) and 5-register prologue (20-byte stack frame); nested loop core (inner test `slti`/`bne`, address computation, compare, `jal swap`, decrement, outer loop); epilogue described; 9 lines of C → 35 lines of MIPS.
- **Performance discussion:** time is the only accurate performance measure; JIT Java 2.1× faster than unoptimized C and within 1.13× of best optimized C; inlining `swap` avoids 4 instructions but enlarges code; better algorithm (Quicksort vs Bubble Sort) worth up to three orders of magnitude.
- **Source note:** §2.10–2.13 source ranges; Figures 2.28–2.29 discussion pp. 139–141.
- **Inline code walkthroughs (3):** `swap`, `sort` prologue, inner loop excerpt (outer loop and epilogue summarized in prose).
- **Weak spots:** the 35-line `sort` listing is an excerpt (prologue, inner loop, outer-loop summary, epilogue described) rather than a line-for-line reproduction; `jal`/`jr`/`$sp` mechanics are flagged as §2.8 material; the numeric cells of the textbook's Figure 2.28 table are not reproduced because the extracted table was garbled — only claims stated in the running text and clearly readable Figure 2.29 ratios are used. No diagram, table, or boxed example in this section.

### 2.14 Arrays versus Pointers (pp. 20–21)

- **Explanation:** `clear1(int array[], int size)` vs `clear2(int *array, int size)`; `array[i]` means `*(array + i)`; pointer increment = +4 bytes for `int *`; `clear1` MIPS (6 loop-body instructions: `sll`, `add`, `sw`, `addi`, `slt`, `bne`); `clear2` MIPS (hoisted bound calculation; 4 loop-body instructions: `sw`, `addi`, `slt`, `bne`); strength reduction; induction-variable elimination; hoisting the bound; both assume `size > 0`.
- **Table:** array vs pointer comparison (loop variable, address per iteration, loop bound, instructions per iteration, readability, assumptions).
- **Inline code walkthroughs (2):** `clear1` and optimized `clear2`.
- **Exam note:** 2017 Q2(a)–(c) guidance — translate both, encode both, expect pointer version faster (strength reduction, hoisted bound, 6 → 4 instructions), same number of stores, compilers may narrow the gap.
- **Weak spots:** only the optimized `clear2` is shown (the textbook's first un-hoisted pointer loop is described in prose only); pointer aliasing/compiler limitations not discussed; full 2017 `increment1`/`increment2` solutions left as an exercise.

### Exam focus (pp. 21–22)

- **Table:** exam theme → sections → past-paper evidence → what to practise (C→MIPS, decimal/binary machine code, array vs pointer performance, branch-offset hardware, synchronization, translation pipeline).
- **Field-splitting recipe:** six numbered steps (expand pseudoinstructions → identify format → decimal fields → exact binary widths → concatenate → nibble grouping for hex).
- **Exam-note box:** worked patterns from 2013 Q4 (`lw $V0, 4($V1)` → `0x8C620004`) and 2026 midterm part 1 (third-element update: `lw`/`sw` fields `35 | 9 | 8 | 8` and `43 | 9 | 8 | 8`; `add` fields `0 | 8 | 12 | 8 | 0 | 32`).
- **Common traps checklist:** 8 bullets (offset 8 for third element, register numbers, branch direction, branch offset formula, immediate extension, `shamt`, performance-answer phrasing, time vs instruction count).
- **Weak spots:** no complete worked solution for 2011 Q1 or 2017 Q2(a)–(b) (recipes plus patterns only); the 2014 Q2 procedure-call question is excluded by scope; "Translation pipeline" row is background revision, not an exam question.

## Diagram list (4 original Typst vector figures)

All four are local vector drawings built from the shared template palette and helpers (`field-row`, boxes, arrows, grids); each has a numbered caption ("Figure N: …") and an in-text reference.

| # | PDF page | Section | Caption (as printed) | Built from | In-text reference |
|---|---|---|---|---|---|
| Figure 1 | 6 | 2.3 | "How `lw $t0, 32($s3)` computes its memory address. The 16-bit offset field is sign-extended and added to the base register; the sum is a byte address, so word element `A[8]` lies 32 bytes (not 8 bytes) from the base. The selected word is then loaded into the destination register named by `rt`." | `field-row` I-format fields; base + offset grid; padded memory word strip (0x1018–0x1024 with `A[8]` highlighted); load result box | `@fig-memaddr` in §2.3 |
| Figure 2 | 9 | 2.5 | "The three MIPS instruction formats. Every instruction is 32 bits. R-format divides the low 16 bits into `rd`, `shamt` and `funct`; I-format uses those same 16 bits as one address/immediate field; J-format uses 26 bits for a target address. Field widths are shown in bits." | three stacked `field-row` diagrams (6/5/5/5/5/6, 6/5/5/16, 6/26) with bit-range labels | `@fig-formats` in §2.5 |
| Figure 3 | 13 | 2.7 | "Control flow of the exam loop `for (i = 0; i < n; i++) z[i] = z[i + 1];`. The test sits at the top (`Loop`), the branch leaves to `Exit` when the condition is false, and the unconditional jump at the bottom is the back edge that repeats the loop." | vertical flow boxes (initialise → test with `slt` + `beq` → body → update → `j Loop` back edge) with labelled arrows | `@fig-loop` in §2.7 |
| Figure 4 | 17 | 2.12 | "The C translation hierarchy. The compiler turns C source into assembly (`.s`), the assembler turns assembly into an object file (`.o`), the linker combines object files and library routines into an executable, and the loader places the executable in memory and starts it." | four tool chips (compiler, assembler, linker, loader) + artifact boxes + arrows | `@fig-pipeline` in §2.12 |

## Worked-example boxes (10)

| # | Section | Title | What it works through |
|---|---|---|---|
| 1 | 2.2 | Compiling C assignments into MIPS | `a = b + c; d = a - e;` and `f = (g + h) - (i + j)` with temporaries |
| 2 | 2.3 | Compiling C when an operand lives in memory | `g = h + A[8]`, `A[12] = h + A[8]`; byte offsets 32 and 48 |
| 3 | 2.4 | Two's complement conversions and sign extension | −4 from binary; −13 to `0xFFFFFFF3`; ±2 sign extension; signed vs unsigned `0xFFFFFFFF` |
| 4 | 2.5 | Encoding `lw $t0, 4($t1)` — the exact field-splitting method | I-format template → `35 | 9 | 8 | 4` → 6/5/5/16 binary → `0x8D280004` |
| 5 | 2.5 | Encoding an R-format instruction and decoding one | `add $t0, $s1, $s2` → `0x02324020`; decode `0x00AF8020` → `add $s0, $a1, $t7` |
| 6 | 2.6 | Logical operations worked on bit patterns | AND/OR/NOR results; `sll $t2, $s0, 4` decimal fields `0 | 0 | 16 | 10 | 4 | 0` |
| 7 | 2.7 | Exam-style translation: `for (i = 0; i < n; i++) z[i] = z[i + 1];` | register map, full MIPS loop, rationale, `move` expansion for encoding |
| 8 | 2.10 | Loading the 32-bit constant `0x003D0900` into `$s0` | `lui $s0, 61` = `0x3C10003D`; `ori $s0, $s0, 2304` = `0x36100900`; `lui $t0, 255` = `0x3C0800FF` |
| 9 | 2.10 | Encoding the textbook while-loop: branch offset and jump target | addresses 80000–80020; `bne` offset 2 → `0x15150002`; `j Loop` field 20000 → `0x08004E20` |
| 10 | 2.12 | Linking two modules: placement and patching | text/data placement (`0x00400100`, `0x10000020`), `$gp = 0x10008000`, `lw`/`sw` offsets, `jal 0x00400100` → field `0x00100040` |

Unboxed code walkthroughs: atomic exchange (2.11); `swap`, `sort` prologue, `sort` inner loop (2.13); `clear1`, `clear2` (2.14).

## Exam-note boxes (9 including the scope note)

| # | Section | Content | Past-paper anchors |
|---|---|---|---|
| 1 | 2.1 | Numbered exam registers (`$9`, `$12`) vs named registers; use register-number table | 2026 midterm part 1 |
| 2 | 2.1 | Scope note: §§2.8–2.9 excluded; `jal`/`jr`, stack frames, syscalls only flagged when an in-scope example uses them | Course scope |
| 3 | 2.3 | C→MIPS habits: register mapping, ×4 index scaling, one op per instruction; third-element offset 8 example; multicore pointer | 2011 Q1, 2017 Q2, 2026 midterm p1 Q1(a) |
| 4 | 2.5 | Decimal/binary machine-code field splitting; expand pseudoinstructions first; `lw $V0, 4($V1)` = `0x8C620004` | 2009 Q5(b)–(c), 2011 Q2–Q3, 2013 Q4, 2014 Q3, 2016 Q3, 2026 midterm p1 Q3 |
| 5 | 2.7 | Four-part loop template; procedure-calling part flagged out of scope | 2011 Q1, 2016 Q3, 2017 Q2(a), 2026 midterm p1 Q1; 2014 Q2 |
| 6 | 2.10 | Why shift-left-2 on the branch-offset path; necessity; alternative | 2017 Q1(a)–(b) |
| 7 | 2.11 | Multicore vs multi-process synchronization; `ll`/`sc` and context switches | 2026 midterm p1 Q1(b) |
| 8 | 2.14 | Array vs pointer performance expectation and justification | 2017 Q2(a)–(c) |
| 9 | Exam focus | Worked field patterns for 2013 Q4 and 2026 midterm part 1 Q3 | 2013 Q4; 2026 midterm p1 |

## Data tables (13)

1. §2.3 — load/store data transfer vs register-register arithmetic.
2. §2.4 — unsigned, sign-and-magnitude, one's complement, two's complement comparison.
3. §2.5 — register names and numbers (`$zero` … `$ra`).
4. §2.5 — `add $t0, $s1, $s2` decimal/binary field split.
5. §2.5 — R/I/J format comparison (fields, instructions, last-field meaning).
6. §2.5 — reference encoding table (19 instructions; opcode, funct, field roles).
7. §2.5 — `lw $t0, 4($t1)` decimal/binary field split.
8. §2.6 — logical operations (C operator, Java operator, MIPS instruction, meaning).
9. §2.10 — while-loop encoding table (address, instruction, decimal fields, hex).
10. §2.10 — five MIPS addressing modes.
11. §2.12 — pseudoinstruction expansions.
12. §2.14 — array vs pointer comparison.
13. Exam focus — exam theme map.

## Coverage against the required exam patterns

| Required pattern | Where covered |
|---|---|
| C→MIPS translation (2011 Q1, 2017 Q2, Midterm 2026 p1 Q1) | §2.3 exam note; §2.7 worked example + exam note; §2.14 code walkthroughs + exam note; Exam focus map |
| Decimal/binary machine code with field splitting (2011 Q2–Q3, 2013 Q4, 2014 Q3, 2016 Q3, Midterm p1 Q3) | §2.5 worked examples 4–5 + exam note; §2.10 worked example 9; Exam focus recipe + exam note |
| Pointer vs array performance (2017 Q2c) | §2.14 explanation, table, exam note; Exam focus map |
| Branch/loop assembly | §2.7 Figure 3 + worked example + exam note; §2.10 worked example 9 + 2017 Q1 exam note |
| 2017 Q1(a)–(b) shift-left-2 hardware question | §2.10 exam note |

## Weak spots, caveats and unverified claims

- **Excluded scope:** §§2.8–2.9 are absent as sections. `jal`/`jr`/`$sp` appear only in the textbook-level `sort` example (flagged as §2.8 material) and `jal` in the §2.12 linking encoding example. No procedure-call or syscall teaching.
- **§2.13 condensation:** full 35-line `sort` listing is not reproduced; prologue, inner loop, outer-loop summary and epilogue description are shown. Figure 2.28's numeric table was garbled in the extracted text, so only running-text conclusions are stated; Figure 2.29 ratios used (unoptimized C 1.00, interpreted Java 0.12, JIT 2.13, O3 C 2.41; JIT 2.1× unoptimized C, within 1.13× of best optimized C; up to three orders of magnitude for a better algorithm) were readable in the extraction.
- **Encoding cross-check:** the decimal/hex encodings printed in the guide were checked by recomputing the 32-bit fields (`add $t0,$s1,$s2` = `0x02324020`; `lw $t0,4($t1)` = `0x8D280004`; while-loop hex values `0x00134880`, `0x01364820`, `0x8D280000`, `0x15150002`, `0x22730001`, `0x08004E20`; `lui $s0,61` = `0x3C10003D`; `ori $s0,$s0,2304` = `0x36100900`; `lui $t0,255` = `0x3C0800FF`; `lw $V0,4($V1)` = `0x8C620004`).
- **Printed page citations:** only verified textbook printed pages are cited in the guide: p. 114 (`j` range/256 MB elaboration), p. 118 (decoding `0x00AF8020`), source ranges pp. 62–95 / 111–144 and pp. 111–140 / 139–141. Cross-chapter mentions (Chapter 3 for biased floating-point exponents, Chapter 4 for datapath use) are pointers, not page citations.
- **Pseudoinstructions:** expansions follow the textbook's §2.12 examples; other assemblers may choose different scratch registers or sequences (e.g. `$at` use for `blt`).
- **Figure placement:** Figure 1 appears after the §2.3 worked example and pitfall (to avoid a half-page gap); the surrounding prose still references it via `@fig-memaddr`.
- **Exam labels:** past-paper question numbers come from `data/extraction/coa/exam-transcriptions.md`; 2009/2011/2013/2014/2016/2017/2026 references were taken from that file, not re-checked against original scans.
- **Visual QA:** cover, contents and representative pages rendered with `pdftoppm` and inspected; final build is 22 A4 pages with no overflow; figures on pp. 6, 9, 13, 17.
