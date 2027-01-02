# OS Final 2025 Explainer Videos — Design

**Status:** Proposed — awaiting owner approval  
**Date:** 2027-01-02

## Intent

Create a YouTube-style, student-friendly video series that helps FCAI students
review the OS Final 2025. The source bank has no official answer key, so the
videos must present explanations as the bank's model answers, not as official
solutions.

## Goals

- Summarize the 20 true/false items and 20 MCQs by topic rather than reading
  every item aloud.
- Spend the detailed teaching time on the written problems, using the exact
  canonical data, calculations, and stated assumptions.
- Use a consistent widescreen visual language with clear narration, animated
  diagrams, and readable labels.
- Keep the videos useful as a study resource: state formulas, show intermediate
  reasoning, and distinguish printed exam wording from assumptions in the bank.

## Non-goals

- Reproduce the paper scan or present the generated model answers as an official
  answer key.
- Read all 40 objective questions and options one by one.
- Add background music or decorative effects that compete with the explanation.

## Approaches

1. **One short exam overview.** Rejected because it cannot give the requested
   extra time to the written solutions.
2. **Detailed multipart series — selected.** The owner chose topic-grouped
   objective review and more time on written problems. Separate installments
   keep worked examples readable and let students revisit a topic.
3. **One long generated video.** Rejected because dense formulas and tables
   would be hard to follow, and a single generated clip may not support the
   needed length reliably.

## Proposed series

1. **Rapid review by topic:** the true/false and MCQ sections, grouped around
   OS basics and system calls, processes, scheduling, memory management, virtual
   memory, IPC, and synchronization. Highlight common traps rather than reciting
   each item.
2. **TLB effective access time:** hit path 120 ns, miss path 220 ns, and
   weighted EAT 130 ns; show the formula and assumptions.
3. **Page replacement:** trace the 20-reference string with three frames,
   explaining LRU and FIFO and showing their totals of 12 and 15 faults.
4. **CPU scheduling:** walk through FCFS, non-preemptive SJF, SRTF,
   non-preemptive priority, preemptive priority, and RR with quantum 3. State
   turnaround/waiting formulas and tie rules. Note that the paper's prose names
   four algorithms while its result tables ask for six. The canonical solution
   identifies SRTF as the minimum-average choice (6.50 ms TAT, 2.75 ms WT).
5. **Synchronization:** explain mutual exclusion, progress, and bounded waiting,
   then show why `empty` and `full` do not replace the bounded-buffer mutex.

## Presentation

- English narration is the default, matching the source material and the
  conversation; the owner may request another language before production.
- Widescreen 16:9, energetic but clear educational pacing, with a brief intro
  and recap in each installment.
- Prefer diagrams, timelines, and short labels over dense blocks of generated
  on-screen text. Show equations and exact values only where they are central
  to a worked solution.
- Use the installed video generator for the video output. If its supported
  clip length requires it, split an installment into shorter self-contained
  clips while preserving the five-part order.

## Source and accuracy constraints

- Use `data/exams/os/index.json` and `data/questions/os/bank.json` as the
  canonical source.
- Preserve the stated assumptions for the TLB model, LRU/FIFO trace, and
  scheduling ties. Do not imply that unstated scheduling conventions appeared
  in the paper.
- Avoid inventing question details, results, or instructor/official-key
  endorsements.

## Acceptance

- Five ordered installments cover every paper section at the agreed depth.
- The TLB arithmetic, page-fault totals, scheduling charts/averages, and
  synchronization conditions match the canonical bank.
- Narration and visuals remain understandable without relying on tiny text.
- Deliver the generated video files and a short content/accuracy note.
