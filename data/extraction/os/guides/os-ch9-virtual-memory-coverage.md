# Chapter 9 — Virtual Memory: coverage notes

The [Typst source](../../../../scripts/study-guide-generation/typst/os/os-ch9-virtual-memory.typ) builds the [21-page A4 guide](../../../study-guides/os/pdfs/os-ch9-virtual-memory.pdf). It uses the shared OS cover and study-guide helpers.

## Sections and visuals

| Pages | Section | Worked material and visuals |
| --- | --- | --- |
| 3–4 | §9.1 Background | Chapter roadmap and sparse address-space mapping (Figs. 1–2); address translation with the offset preserved. |
| 5–7 | §9.2 Demand Paging | Resident vs. illegal vs. nonresident entries, PTE fields, fault-handler decisions, instruction restart, and the two EAT paths (Figs. 3–7); EAT sensitivity and a 10% slowdown bound (Table 1). |
| 8 | §9.3 Copy-on-Write | Parent and child before and after one write (Fig. 8); counting copies across repeated stores; zero-fill and `vfork()`. |
| 9–15 | §9.4 Page Replacement | Free-frame and dirty-victim branches (Fig. 9), split FIFO/OPT/LRU traces and the Belady comparison (Tables 2–5), clock before and after (Fig. 10), enhanced second chance and other policy comparisons (Tables 6–8). |
| 16–17 | §9.5 Allocation of Frames | Minimum frames, equal and proportional shares, local vs. global victim sets (Figs. 11–12 and Table 9), and the Final 2024 rounding exercise. |
| 18–19 | §9.6 Thrashing | Admission feedback loop, locality transition across working-set windows, and PFF decisions (Figs. 13–15); worked total-demand calculation. |
| 20–21 | Exam focus | Separate Final 2025 trace continuation (Table 10), frame-table answer method, past-paper map (Table 11), and quick checks. |

## Sources and exam alignment

- **Textbook:** Silberschatz, Galvin & Gagne, *Operating System Concepts*, 9th ed., §§9.1–9.6, pp. 397–430.
- **Course materials:** Lecture 07, *Chapter 9 — Virtual Memory* (deck labels cited per section), and Lab 6, *Memory Management* (demand paging and replacement exercises).
- **Exam references:** 44 Chapter 9 items matched against `data/questions/os/bank.json` and `data/exams/os/index.json`: Final 2023 (21), Final 2024 (15), Final 2025 (7), and Midterm 2022 (1).
- **Final 2023 Q3(68)–(70):** 22 references, three initially empty frames. LRU: 12 faults. FIFO: 12 replacements, corresponding to 15 faults minus three empty-frame loads. OPT: 9 faults. Q2(51) belongs to Chapter 8 (TLB).
- **Final 2024 Q2(3)(b):** Same 22 references, but all three totals are faults: LRU 12, FIFO 15, OPT 9. The paper prints the part as `b.`. Q1(37) uses 128 frames and virtual sizes 30 and 215 pages; the largest fractional remainder receives the last frame, yielding 16 and 112.
- **Final 2025, second printed Q3:** Its 20 references match the textbook example. The first 12 are shared with the 22-reference exam string. LRU gives 12 faults and FIFO 15. These are worked results; the exam index records no official key.

## Verification

- `npm run build:guides -- os-ch9-virtual-memory` completed without Typst errors or warnings (Typst 0.15.1). `typstyle --check` passed. The PDF still matches the index's 21-page count.
- An independent simulation checked frame contents, hit/fault flags, and eviction entries for every column in each trace. The Belady example gives 9 FIFO faults with three frames and 10 with four.
- All 21 pages were rendered to PNG with `pypdfium2` and Pillow and visually checked. The output has 15 numbered figures and 11 numbered tables with in-text references. Text-bound checks found no out-of-page characters; page review found no blank pages, clipping, split trace panels, or orphaned headings.
