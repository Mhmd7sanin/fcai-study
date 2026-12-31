# Subject Spec — Computer Architecture & Organization (`coa`, CS331)

> Canonical chapter map: [`../05-coa-visualization-map.md`](../05-coa-visualization-map.md)
> (includes the shipped-viz source-fidelity audit).

## Source inventory (doc 01 §0 — verified 2026-12-31)

| Source | Location | Notes |
|---|---|---|
| Syllabus txt | `subjects/coa/Exam syllabus.txt` | Ch 1 whole · Ch 2 to 2.14 excl. 2.8/2.9 · Ch 4 to 4.10 · Ch 5 to 5.5 |
| Textbook | `subjects/coa/Book/Computer Organization and Design_ The Hardware_Software Interface.pdf` | Patterson & Hennessy, MIPS chapters |
| Lectures | `subjects/coa/lectures/Lecture 01–11…pdf` | Dr. Laila Al-Safoury; Lec 09 Pipeline, Lec 10 Hazards, Lec 11 Hazards Datapath fix pipeline/hazard terminology |
| Labs | `subjects/coa/labs/Lab 1–5…pdf` | C, arithmetic, MIPS syscalls (QtSpim), conditionals, loops — register/instruction naming |
| Study guides | `scripts/study-guide-generation/typst/coa/ch{1,2,4,5}-*.typ` | exam-matters notes quote past papers (2009–2017, Midterm 2026); ch5 carries the §5.3 worked traces + real-size recipe |
| Question bank | `data/questions/coa/` | bank phrasing: forwarding/bypassing, bubble, direct-mapped (dominant terms) |

## Naming/parameter anchors (verbatim from sources)

- Pipeline stages: IF · ID · EX · MEM · WB; hazards = structural / data / control.
- Data-hazard fixes (Lec 10): Pipeline Stall · **Forwarding (aka Bypassing)** ·
  Stall+Forwarding for load-use (exactly one bubble); register file write in
  first half (WB) / read in second half (ID) makes distance-3 RAW safe.
- Cache: address = **tag : index** (+ offset within block); index = low-order
  log₂(number of blocks) bits of block address; per-line **valid bit**;
  textbook trace = 8 one-word lines, refs 22,26,22,26,16,3,16,18,16 (5 misses / 4 hits);
  AMAT vocabulary = hit time · miss rate · miss penalty (§5.4).
- Exam calculation form (§5.3): real cache size from data capacity + block
  size + address width (Final 2014/2016 style) — reserved for the §5.4 stepper.

## Shipped visualizers

`subjects/coa/cache/` · `subjects/coa/pipeline/`
(under `web/src/features/visualizers/subjects/coa/`).
