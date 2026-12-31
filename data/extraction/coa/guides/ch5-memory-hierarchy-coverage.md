# Chapter 5 — Large and Fast: Exploiting Memory Hierarchy: coverage notes

Companion to `data/study-guides/coa/pdfs/ch5-memory-hierarchy.pdf` (21 A4 pages; source `scripts/study-guide-generation/typst/coa/ch5-memory-hierarchy.typ`).
Scope: §5.1–5.5 only (CS331 syllabus, no lectures) plus an `== Exam focus`. All content is grounded in the extracted 5th-edition Chapter 5 (§5.1 pp. 374–378, §5.2 pp. 378–383, §5.3 pp. 383–398, §5.4 pp. 398–418, §5.5 pp. 418–423) and the past-exam transcriptions (`data/extraction/coa/exam-transcriptions.md`). Out of scope and not covered: virtual machines (§5.6), virtual memory (§5.7), the detailed cache-controller/coherence material of §5.8–5.10, and RAID (§5.11).

Component counts: 5 diagrams, 15 `#example` boxes, 12 tables, 11 definition boxes, 5 keypoints, 4 pitfalls, 3 exam-note boxes, 5 source notes.

## Section-by-section coverage

### 5.1 Introduction
- Problem statement (unlimited fast memory is unaffordable; hierarchy bridges fast/small and large/slow using locality + block moves); library-desk analogy (desk = cache, shelves = next level, book = block, working set).
- Definitions: principle of locality (temporal/spatial); memory hierarchy (size and access time rise with distance, cost per bit falls; data copied between two adjacent levels at a time; upper level is a subset of lower; total capacity = largest level).
- Table: temporal vs spatial locality (definition + where it appears in real programs).
- Worked example: reading locality off a C summation loop (`sum`, `i` temporal; loop instructions both; `a[i]` spatial).
- Figure 1: memory hierarchy pyramid with CPU/registers, SRAM cache, DRAM main memory, flash/SSD, magnetic disk, with 2012 access times and costs per GiB.
- Table: hit/miss vocabulary (block/line, hit, miss, hit rate, miss rate, hit time incl. hit/miss detection, miss penalty: replace + fetch + deliver).
- Keypoint: hierarchy exploits temporal locality by keeping recent data close and spatial locality by moving multiword blocks; caching is prediction. Pitfall: a cache changes time, not correctness; capacity is the largest level, not the sum.
- Exam note: locality is a programming question — Final 2014 Q1, 2016 Q3 (also R2000 assembly/machine code), 2017 Q4; tie to the model answer in Exam focus.

### 5.2 Memory Technologies
- Table: SRAM / DRAM / flash / magnetic disk — access time, cost per GiB (2012), bit storage and key properties, role in hierarchy.
- SRAM: fixed access time, no refresh, 6–8 transistors per bit, caches on chip.
- DRAM: one transistor + capacitor per bit, refresh (milliseconds, row read/write), row buffer, SDRAM bursts, DDR (both clock edges; DDR4-3200 = 3200 Mt/s at 1600 MHz), banks/interleaving (four banks → 4× bandwidth), DIMMs/ranks (DDR4-3200 → 25,600 MB/s = PC25600), memory rank.
- Flash: EEPROM type, nonvolatile, reads cheaper than writes, write wear-out/controller wear leveling, defective-cell mapping, gap between DRAM and disk, SSDs/mobile.
- Disk: definition box for platters, RPM, tracks, sectors (512–4096 B, smallest read/write unit), cylinder; three-stage access (seek, rotational latency, transfer); disk-controller cache.
- Worked example: access time of a 4 KiB block on a 7200 RPM disk with 9 ms average seek and 150 MB/s transfer → 9 + 4.167 + 0.027 ≈ 13.19 ms.

### 5.3 The Basics of Caches
- Direct-mapped cache mapping (`line = block address mod number of blocks`; power-of-2 → low-order bits), 8-block example (addresses 1/9/17/25 → line 1); definition box for tag and valid bit (full block address = tag : index; valid = 0 → no hit regardless of tag).
- Worked example: nine-reference trace (22, 26, 22, 26, 16, 3, 16, 18, 16) through an empty 8-block direct-mapped cache — 5 misses, 4 hits, hit rate 44.4%, miss rate 55.6%; final conflict evicts block 26 for 18.
- Pitfall: index selects the line, not the tag; never compare index/full address with stored tag.
- Address fields: tag / index / block offset; alignment (2 byte bits + m word bits); formulas `tag = 32 − (n + m + 2)` and `total cache bits = 2^n(2^m·32 + tag + 1)`; naming convention (quoted cache size = data only).
- Worked example: decoding a 32 KiB direct-mapped cache with 32-byte blocks and `0xAD1EAF6C` — 10-bit index (line 379), 5-bit offset, 17-bit tag `0x15A3D`, real size 280,576 bits = 34.25 KiB; word 3, byte 0.
- Figure 2: 32-bit address fields for that cache (17 tag, 10 index, 3 word, 2 byte) with the example address split.
- Real size vs data size: textbook 16 KiB warm-up (1024 lines, 18-bit tag, 147 bits/line → 150,528 bits = 18.4 KiB, 1.15×).
- Worked example: Final 2014 Q5 — 1 MB data, 64-bit addresses, 4-word blocks → 65,536 blocks, index 16, offset 4, tag 44, 173 bits/line, 11,337,728 bits = 1,384 KiB = 1.3516 MiB; write-back variant 11,403,264 bits = 1,392 KiB = 1.3594 MiB.
- Worked example: Final 2016 Q2 — 2 MB data, 4-word blocks → 131,072 blocks, index 17, offset 4. 64-bit: tag 43, 172 bits/line, 22,544,384 bits = 2,752 KiB = 2.6875 MiB. 32-bit: tag 11, 140 bits/line, 18,350,080 bits = 2,240 KiB = 2.1875 MiB. Dirty-bit variants: 2,768 KiB (2.7031 MiB) and 2,256 KiB (2.2031 MiB).
- Figure 3: direct-mapped lookup flow — index selects one line, compare tag and check V = 1; hit uses offset/MUX; miss stalls, fetches block, fills line, restarts.
- Multiword blocks/spatial locality: block address = byte address / block size (example 1200 → block 75 → line 11 in 64-block cache, bytes 1200–1215); miss-rate benefit vs growing penalty/competition; early restart and critical-word-first.
- Table: 32 KiB data, 32-bit addresses — 4 B / 16 B / 32 B / 64 B blocks → 8,192 / 2,048 / 1,024 / 512 blocks, index 13 / 11 / 10 / 9, offset 2 / 4 / 5 / 6, tag 17 throughout, 50 / 146 / 274 / 530 bits per block, real size 50 / 36.5 / 34.25 / 33.125 KiB (1.56× to 1.035×).
- Handling misses: pipeline stall (not interrupt), instruction miss uses PC − 4; four steps (send PC−4, read memory, write data/tag/V = 1, restart); data miss same pattern; in-order processor assumption.
- Writes: definition boxes for write-through (write both cache and next level; write allocate vs no write allocate) and write-back (update cache only, dirty bit, write back on replacement, more complex); write-through store cost (base CPI 1.0, 10% stores, 100 cycles/store → CPI 11) and write buffer; write-back store hit check/store buffer, write-back buffer; table comparing policies (when memory updates, traffic, extra state, write path, buffer roles).
- FastMATH (inline example, not an `#example` box): 12-stage pipeline, split 16 KiB I-cache and D-cache, 64-byte blocks → 256 blocks each; 8 index bits (13–6), 4 block offset (5–2), 2 byte (1–0), 18 tag (31–14); per-application write-through or write-back with one-entry write buffer; SPEC CPU2000 miss rates ~0.4% I-cache, ~11.4% D-cache, combined ~3.2%; unified 32 KiB cache 3.18% vs split 3.24% — split doubles bandwidth, so miss rate alone is not the whole story.

### 5.4 Measuring and Improving Cache Performance
- CPU time = (execution cycles + memory-stall cycles) × clock cycle time; read-stall and write-stall formulas; write-buffer stalls and assumptions (≥4-word buffer, memory ~2× write rate) leading to combined memory-stall formula in both accesses and misses-per-instruction forms.
- Worked example (textbook pp. 400–401): I-cache miss 2%, D-cache miss 4%, base CPI 2, penalty 100, loads/stores 36% → 2.00 instruction stalls + 1.44 data stalls + base 2 = CPI 5.44; speedup with perfect cache = 2.72×. With improved base CPI 1: CPI 4.44, perfect-cache speedup 4.44×, stall share 63% → 77% (Amdahl's law).
- Pitfall: equations ignore hit time; larger/more-associative caches can raise hit time and that cost hits every access → compare designs with AMAT.
- Definition box: AMAT = hit time + miss rate × miss penalty.
- Worked example (textbook p. 402): 1 ns clock, 20-cycle penalty, 5% miss rate, 1-cycle hit → AMAT = 1 + 0.05×20 = 2 cycles = 2 ns.
- Worked example: two-level AMAT — L1 1 ns/5%, L2 local miss 20%/5 ns, memory 100 ns → 1 + 0.05(5 + 0.20×100) = 2.25 ns vs 6 ns L1-only (≈2.67×); common error using global 1% in the inner term gives wrong 1.30 ns.
- Associativity: definition box for direct mapped / fully associative / set associative (set = block mod number of sets, sets = blocks / n, parallel tag compares); table comparing the three placements (sets/index, tag width, comparators, miss rate, hardware/hit time, replacement); keypoint on holding size fixed and doubling associativity (set count halves, index −1, tag +1, comparators double).
- Figure 4: 2-way set-associative cache, 4 sets × 2 ways; block 12 (1100₂) → set 0, tag 11; example state way 0 = block 12 (V=1, tag 11), way 1 = block 8 (V=1, tag 10); parallel compares + 2-to-1 MUX hit condition.
- Worked example (textbook pp. 405–406): sequence 0, 8, 0, 6, 8 over 4 one-word-block caches — direct mapped 5 misses, 2-way 4 misses, fully associative 3 misses (LRU); cache size and associativity not independent.
- SPEC CPU2000 diminishing returns: 64 KiB D-cache, 16-word blocks — 10.3% (1-way) → 8.6% (2-way) → 8.3% (4-way) → 8.1% (8-way).
- Replacement: LRU definition; 2-way LRU needs one bit per set; exact LRU cost grows with associativity (§5.8 covers approximations — out of scope); direct mapped has no choice.
- Multilevel caches: L2 on chip, consulted on L1 miss; L2 hit → L1 miss penalty = L2 access time; L2 miss → main memory; optional L3; definition box local vs global miss rate.
- Worked example (textbook pp. 410–411): 4 GHz (0.25 ns/cycle), base CPI 1.0, L1 miss 2%, memory 100 ns → penalty 400 cycles, CPI = 1 + 2%×400 = 9.0. Add L2 5 ns/20 cycles, global miss to memory 0.5% → CPI = 1 + 0.02×20 + 0.005×400 = 3.4, speedup ≈ 2.65× (textbook 2.6×); equivalent accounting 0.3 + 2.1 stalls; L2 local miss rate 25%.
- L1 design centers on hit time, L2 on miss rate (often ≥10× L1 size, larger blocks, higher associativity; L2 <10 cycles vs main memory >100).
- Keypoint: textbook §5.4 Check Yourself — L1 cares about hit time, L2 about miss rate (answer 1).
- Blocking: radix sort vs quicksort memory behavior; "use all data in a block before replacement"; matrix DGEMM 32×32 (24 KiB total in 32 KiB L1), `do_block` submatrices, BLOCKSIZE.
- Worked example: memory words for N = 960, BLOCKSIZE = 32 — unblocked 2N³ + N² = 1,770,393,600; blocked 2N³/B + N² = 56,217,600; ratio ≈ 31.5 (predicted factor 32); textbook measured ≤2× gain unblocked slowdown at 960×960 vs <10% blocked.
- Keypoint: three levers — reduce miss rate (associativity, blocking, locality), reduce miss penalty (multilevel), protect hit time; autotuning/tuning block sizes at runtime.

### 5.5 Dependable Memory Hierarchy
- Dependability motivation (redundancy from Chapter 1); service accomplishment vs interruption, failures/restorations, permanent vs intermittent faults.
- Definition box: reliability (continuous service, MTTF, AFR) vs availability (`MTTF/(MTTF+MTTR)`, MTTR, MTBF = MTTF + MTTR).
- Worked example (textbook pp. 418–419): 1,000,000-hour MTTF ≈ 114 years; 50,000 servers × 2 disks = 100,000 disks; AFR = 8760/10⁶ = 0.876%; 876 failures/year (>2/day).
- Table: nines of availability (90% → 36.5 days/year down to 99.999% → 5.26 minutes/year).
- Fault vs failure; fault avoidance, fault tolerance, fault forecasting.
- Hamming distance definition + example (011011 vs 001111 differ in bits 2 and 4; distance 2 detects single error, distance 3 corrects it by nearest codeword).
- Parity: odd/even parity; parity bit makes N+1 bits even; worked example byte 31 (`00011111`, five 1s → parity bit 1 → `000111111`); MSB flip → seven 1s, detected; two MSB flips → eight 1s, undetected; odd-error detection/even-error miss rationale.
- Hamming SEC: minimum distance 3; 5-step construction (number from 1, parity at powers of 2, data elsewhere, parity p_j checks positions with bit j set, even parity); read-side syndrome `c8c4c2c1` locates flipped bit (0000 = none); 4 parity bits for 8 data bits (12-bit codeword).
- Worked example (textbook p. 422): encode `10011010₂` → p1=0, p2=1, p4=1, p8=0 → `011100101010`; flip bit 10 → `011100101110`, recomputed checks p1 pass, p2 fail, p4 pass, p8 fail → syndrome 1010₂ = 10 → flip bit 10 back.
- Figure 5: 12-bit SEC codeword for `10011010₂` = `011100101010`, parity positions 1/2/4/8 shaded, check groups, bit-10 flip calculation.
- Check-bit count: `2^p ≥ p + d + 1`; d=8→p=4, 16→5, 32→6, 64→7.
- SEC/DED: add overall parity bit (distance 4); 4-bit data example 7-bit Hamming → 8-bit word (p1 p2 d1 p3 d2 d3 d4 + overall p4); table of four check outcomes (even/even no error; odd/odd single correctable; even/odd error in overall parity bit; odd/even double detected, not correctable).
- Application: 64-bit data needs 1 byte of check bits (72-bit DIMM); brief Chipkill/SDDC elaboration with IBM 3-year cluster figures (90,000 parity-only, 3,500 SEC/DED, 6 Chipkill unrecoverable errors).
- Keypoint: redundancy turns unreliable memory into dependable memory; parity detects odd errors, Hamming SEC corrects one, SEC/DED corrects one and detects two, Chipkill extends to chips.

### Exam focus
- Exam map table: Final 2014 Q5 (5 marks, 1 MB 64-bit DM real size), Final 2016 Q2 (20 = 10+10, 2 MB 64-bit and 32-bit), Final 2014 Q1 (15 = 10+5, locality program), Final 2016 Q3 (20 = 10+5+5, locality program + R2000 assembly/machine code), Final 2017 Q4 (8, two program versions).
- Real-size recipe: 7 steps (B bytes, offset bits, block count, index bits, tag bits, bits per line incl. valid bit / optional dirty bit, total bits and conversion/ratio).
- Summary table: Final 2014 Q5, 2016 Q2 64-bit, 2016 Q2 32-bit — data/block, blocks/index, offset, tag, bits/line, total bits, real size, write-back dirty-bit variants.
- Pitfall: five classic mistakes — omit valid bit; index from bytes instead of blocks; 32-bit tag on 64-bit system (44 or 43); 2-bit offset for 4-word block (16 B → 4 bits); reporting wrong units / no ratio; mention dirty bit if write-back; show every step.
- Exam note: answer skeleton formula string for the real-size question and how to structure 2016 Q2 (state only tag changes between halves).
- Locality program model answer: `#define N 1024`, `int a[N][N]` (4 MiB), `sum_rows` row-major vs `sum_cols` column-major; explanation bullets (C/C++ and row-major layout; temporal locality of `s`/`i`/`j`/loop instructions; spatial locality 64-byte block = 16 ints vs 4096-byte stride thrashing the same set of a 32 KiB, 8-way, 64-byte-block cache; performance effect; linked-list contrast; blocking connection).
- R2000 inner-loop assembly: `li`, `sll`, `addu`, `lw`, `addiu`, `slt`, `bne` with register roles (`$8` base, `$9` N, `$10` sum, `$11` j); note that the column version adds 4096 per stride.
- Machine-code reminder: field splits for `lw $13, 0($12)` → `0x8D8D0000` and `addu $10, $10, $13` → `0x014D5021`.

## Diagrams (5, all original Typst, captioned, referenced from text)
1. **Figure 1** (§5.1) — memory hierarchy pyramid: CPU registers, SRAM cache, DRAM main memory, flash/SSD, magnetic disk; widths suggest capacity; labeled with 2012 access times and costs per GiB.
2. **Figure 2** (§5.3) — 32-bit address-field split for a 32 KiB direct-mapped cache with 32-byte blocks: 17-bit tag (31–15), 10-bit index (14–5), 3-bit word (4–2), 2-bit byte (1–0), with `0xAD1EAF6C` split underneath.
3. **Figure 3** (§5.3) — direct-mapped lookup flow: address → index selects one line → compare stored tag + check valid bit → hit path (offset MUX returns word) vs miss path (stall, fetch block, fill data/tag/V, restart).
4. **Figure 4** (§5.4) — 2-way set-associative cache, 4 sets × 2 ways in total; block 12 (1100₂) maps to set 0 (tag 11); example table with way 0 holding block 12 and way 1 holding block 8, parallel tag compare and 2-to-1 MUX.
5. **Figure 5** (§5.5) — 12-bit Hamming SEC codeword for data byte `10011010₂` = `011100101010₂`; parity positions 1, 2, 4, 8 shaded with p/d labels; check groups and bit-10-flip syndrome calculation.

## Worked examples (15 `#example` boxes + 3 inline worked calculations)
1. Reading locality off a C loop (`sum`, `i`, loop instructions, `a[i]`) (§5.1).
2. Access time of a 4 KiB block on a 7200 RPM disk: 9 + 4.167 + 0.027 ≈ 13.19 ms (§5.2).
3. Tracing nine references through an empty 8-block direct-mapped cache: 5 misses / 4 hits = 55.6% miss rate (§5.3).
4. Decoding `0xAD1EAF6C` in a 32 KiB direct-mapped cache: tag `0x15A3D`, index 379, word 3, byte 0; real size 34.25 KiB (§5.3).
5. Final 2014 Q5 real size: 1 MB data, 64-bit, 4-word blocks → 173 bits/line, 11,337,728 bits = 1,384 KiB = 1.3516 MiB; write-back 1,392 KiB (§5.3).
6. Final 2016 Q2 real size: 2 MB data — 64-bit → 172 bits/line, 2,752 KiB = 2.6875 MiB; 32-bit → 140 bits/line, 2,240 KiB = 2.1875 MiB; dirty-bit 2,768 / 2,256 KiB (§5.3).
7. Cache performance CPI (textbook pp. 400–401): CPI 5.44, 2.72× perfect-cache speedup; base CPI 1 → CPI 4.44, stalls 63% → 77% (§5.4).
8. AMAT (textbook p. 402): 1 + 0.05×20 = 2 cycles = 2 ns (§5.4).
9. Two-level AMAT: 1 + 0.05(5 + 0.20×100) = 2.25 ns vs 6 ns L1-only (≈2.67×); wrong global-rate 1.30 ns shown as common error (§5.4).
10. Misses and associativity (textbook pp. 405–406): sequence 0, 8, 0, 6, 8 → DM 5, 2-way 4, full assoc. 3 misses with LRU (§5.4).
11. Multilevel-cache CPI (textbook pp. 410–411): 9.0 vs 3.4 CPI, ≈2.65× speedup; equivalent accounting 1 + 0.3 + 2.1 (§5.4).
12. Blocking word counts: N=960, B=32 → 1,770,393,600 vs 56,217,600 words, ratio ≈ 31.5 (§5.4).
13. MTTF vs AFR: 1,000,000 h ≈ 114 years; 100,000 disks → AFR 0.876% → 876 failures/year (§5.5).
14. Parity of byte 31: `00011111` → `000111111`; 1-bit flip detected, 2-bit flip missed (§5.5).
15. Hamming SEC encode/decode: `10011010₂` → `011100101010`; bit 10 flip → syndrome 1010₂ = 10 → corrected (§5.5).
- Inline examples: textbook 16 KiB warm-up (18.4 KiB, 1.15×); 32 KiB block-size table (4/16/32/64 B → 50/36.5/34.25/33.125 KiB); FastMATH address fields (256 blocks, 8/4/2/18 bits); write-through store CPI (`1.0 + 100 × 10% = 11`); parity/SEC check-bit counts; matrix 32×32 cache fit (24 KiB of 32 KiB).

## Exam-note boxes (3 `#exam-note` + pitfalls in Exam focus)
- §5.1: locality programming question mapping (Final 2014 Q1, 2016 Q3, 2017 Q4) + pointer to model answer.
- §5.3: real-size questions (Final 2014 Q5, 2016 Q2) — line count from data ÷ block size, only tag changes between 64/32-bit parts; pointer to recipe/table.
- Exam focus: answer skeleton for the real-size question (formula chain + 2016 Q2 structure).
- Related pitfalls: §5.1 cache changes time not correctness; §5.3 index-vs-tag; §5.4 hit-time omission; Exam focus five classic real-size mistakes.

## Weak spots / caveats
- **Page count**: PDF is 21 A4 pages vs the original 14–20 target (cover + TOC = 2, body = 19). Accepted as complete; not recompiled.
- **Source/PDF drift**: the current `.typ` has small post-compile edits (trimmed SRAM and §5.3 intro wording, inserted `#pagebreak()` before `== Exam focus`), so a recompile may paginate slightly differently from the 21-page PDF. This coverage note follows the current `.typ`.
- **Binary MB convention**: 1 MB / 2 MB are treated as 2²⁰ / 2²¹ bytes (cache sizes as powers of two); if a reader uses decimal MB the numeric answers change. The guide states this assumption in the recipe.
- **2012 textbook figures**: access times, prices per GiB, disk rates and SPEC CPU2000 miss rates are the textbook's 2012 illustrative values; trends matter more than exact numbers.
- **Write policy not specified in exam questions**: primary answers assume only data + tag + valid bits; dirty-bit write-back variants are stated separately. If an examiner assumes write-through/no dirty bit, use the primary answer; if write-back, add one bit/line and say so.
- **2016 Q2 tag widths**: 43 bits (64-bit) vs 11 bits (32-bit) follow from the stated formula and 17-bit index / 4-bit offset; a different expected convention (unlikely) would shift the answer. The guide shows all intermediate values so method earns marks either way.
- **Tables not auto-numbered**: `#data-table` has no counter in the template; tables are identified by section/header, not “Table N”.
- **FastMATH miss rates**: 3.24% (split) vs 3.18% (unified) and ~3.2% combined are quoted from the textbook; the prose rounds them and does not recompute the SPEC workload.
- **Textbook wording glitch**: the textbook's Hamming example says “Parity bits 2 and 10 are incorrect. As 2 + 8 = 10, bit 10 must be wrong” — it means check bits p2 and p8 failed (syndrome 8+2=10). The guide uses c8c4c2c1 syndrome notation and gets the same correction.
- **Check Yourself coverage**: only the §5.4 self-check (L1 hit time vs L2 miss rate) is retained as a keypoint; other chapter self-check questions are not reproduced (answers are on textbook p. 498).
- **Chipkill/ECC depth**: Chipkill/SDDC gets only a short elaboration and the IBM reliability figures; CRC/Reed–Solomon and detailed ECC implementation are not covered (outside the §5.1–5.5 exam focus).
- **R2000/machine-code model answer**: the R2000 listing translates only the inner sum loop, not the full 2D traversal or call/return; machine-code field splits are shown for two representative instructions (`lw`, `addu`), not every instruction in the loop.
- **Scope exclusions**: §5.6 virtual machines, §5.7 virtual memory, detailed §5.8–5.10 cache-controller/coherence, and §5.11 RAID are deliberately omitted; references to them are signposts only.
