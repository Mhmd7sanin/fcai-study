# Chapter 8 — Main Memory: guide coverage

- Typst source: `scripts/study-guide-generation/typst/os/os-ch8-main-memory.typ`
- Built PDF: `data/study-guides/os/pdfs/os-ch8-main-memory.pdf`
- Layout: 35 A4 pages, including the cover and contents; 30 numbered vector figures, 16 numbered tables, and 10 worked-example callouts. The guide uses the shared OS template and guide components.

## Sources and coverage

| Section | Primary sources | Figures and coverage |
| --- | --- | --- |
| 8.1 Background | Silberschatz 9e, pp. 351–358; Lecture 06, slides 4–14 | **1–6:** chapter map, base/limit checks, address-binding paths, MMU relocation, dynamic loading, and library-stub resolution. Slide 12 covers dynamic loading beneath a repeated relocation title. |
| 8.2 Swapping | Silberschatz 9e, pp. 358–360; Lecture 06, slides 15–19; Lab 5, p. 3 | **7–9:** resident and backing-store images, dispatcher steps, transfer times, and the pending-I/O hazard. Mobile examples describe the textbook's treatment of whole-process swapping. |
| 8.3 Contiguous Memory Allocation | Silberschatz 9e, pp. 360–364; Lecture 06, slides 20–27; Lab 5, pp. 4–6; Lab 6, slides 10–19 | **10–13:** relocation and limit, five-hole fit-policy trace, compaction, and internal waste. Covers splitting, coalescing, fixed/variable partitions, and the 50-percent rule. |
| 8.4 Segmentation | Silberschatz 9e, pp. 364–366; Lecture 06, slides 28–34; Lab 5, p. 7; Lab 6, slides 25 and 31 | **14–18:** programmer and physical views, STBR/STLR hardware, accepted and rejected references, five-segment memory map, and shared code with private data. |
| 8.5 Paging | Silberschatz 9e, pp. 366–377; Lecture 06, slides 35–51; Lab 5, pp. 8–9; Lab 6, slides 26–33 | **19–25:** hardware, frame placement, bit-level translation, TLB hit/miss, effective access time, valid–invalid protection, and shared frames. Covers both the 32-byte textbook example and a 64 KB worked example. |
| 8.6 Structure of the Page Table | Silberschatz 9e, pp. 378–383; Lecture 06, slides 52–61 | **26–29:** hierarchical page walk, hash buckets and collision chains, inverted mapping, and Solaris TLB/TSB lookup. Solaris is textbook-only. |
| Exam focus | `data/questions/os/bank.json`; `data/exams/os/index.json` | **30:** three translation sketches. Tables map question formats and marks to sections, give paging-arithmetic variants, and support rapid recall. |

## Exam alignment

- **Final 2023:** Q5 (9 marks), the three translation drawings; Q3.65–67 (4.5 marks total), page size, offset width, and maximum resident pages; Q1.12–18 and Q2.47–49, 51, 58, conceptual checks.
- **Final 2024:** Q2.2 (bank source label `Q2(2)`, 10 marks), the same three translation drawings; Q1.9–23, conceptual and calculation items.
- **Final 2025:** Q1.5–6 and 8, protection and fragmentation; Q2.33–38, noncontiguous placement, fit policies, page size and waste, and reentrant code; printed Q3 (5 marks), TLB effective access time. The printed best-fit item has both fragmentation and search-cost readings; the bank's clarified item asks specifically about fragmentation.
- The bank contains 58 Chapter 8 records: 16 each linked to Final 2023 and Final 2024, 10 linked to Final 2025, and 16 chapter practice records. No substantive Chapter 8 midterm item was identified. Exam prompts are paraphrased; no official key was used.

## Checks

- `npm run build:guides -- os-ch8-main-memory` succeeded with Typst 0.15.1 and emitted no compiler warnings.
- Rendered all pages to PNG and reviewed the full sequence and detailed views of the revised diagrams.
- Some extracted text from the ninth edition gives 200 ms for the 100 MB at 50 MB/s swap example. The guide uses 2,000 ms each way and 4,000 ms for two equal transfers, consistent with the calculation and Lecture 06.
