# 06 · Subject Coverage Matrix & Future-Subject Onboarding

Master index across shipped subjects, plus the standing rule for
every subject that joins later (Algorithms, Data Structures, …).
Detail maps: OS → [`04-os-visualization-map.md`](./04-os-visualization-map.md) ·
CAO → [`05-coa-visualization-map.md`](./05-coa-visualization-map.md) ·
Reference → [`03-reference-red-black-tree.md`](./03-reference-red-black-tree.md).

> **First, the engine-vs-subject rule.** The *engine* (doc 01) is
> subject-agnostic and is built once. A *subject* contributes:
> (1) a filled [`templates/subject-visualizer-spec.md`](./templates/subject-visualizer-spec.md),
> (2) one folder per visualizer under
> `web/src/features/visualizers/subjects/<viz-id>/` containing a pure
> machine + tests, (3) registry rows. A new subject must never
> require a new renderer unless its shapes genuinely don't exist yet
> (tree / dag / timeline / grid / fsm / array + one combo view).

## Coverage matrix — shipped subjects

### OS (CS341) — chapters 1, 2, 3, 5, 6, 8, 9

| Ch | Topic | P0 | P1 | P2 | Static-only |
|----|-------|----|----|----|-------------|
| 1 Introduction | | | interrupt timeline | dual-mode/storage posters ✓ | 1.1–1.12 mostly |
| 2 OS Structures | | syscall journey, boot stepper | | comparison posters |
| 3 Processes | state machine, scheduler queues, bounded-buffer IPC | fork/exec, message passing | client–server handshake | `os-ipc` poster ✓ |
| 5 Synchronization | race animator, mutex, semaphore P–C | Peterson, dining philosophers, readers–writers, HW atomics | | |
| 6 CPU Scheduling | **scheduling player (+metrics)** | burst-cycle, compare mode, Monte-Carlo evaluator | multiprocessor board | |
| 8 Main Memory | contiguous allocation, **paging translation** | compaction, segmentation, multi-level PT | swapping | |
| 9 Virtual Memory | demand paging/fault lifecycle, **page replacement**, TLB bolt-on | CoW, thrashing explorer | frame-allocation sliders | |

### CAO (CS331) — chapters 1, 2, 4, 5

| Ch | Topic | P0 | P1 | P2 | Static-only |
|----|-------|----|----|----|-------------|
| 1 Abstractions | | perf-equation + Amdahl explorers | power-wall numbers | eight ideas ✓ |
| 2 Instructions | number studio, **MIPS encoding builder** | branch PC, logical ops, register/mem browser, addressing pair | translation pipeline, arrays-vs-pointers | |
| 4 Processor | **single-cycle datapath stepper**, **pipeline wave**, **hazard animator** | control hazards, exceptions | ILP slider, logic conventions | |
| 5 Memory hierarchy | **cache mapping player** | AMAT stepper (+VM cross-link) | | memory-tech posters ✓ |

### Count check

| | P0 | P1 | P2 | Engine renderer needed |
|--|----|----|----|------------------------|
| OS | 8 | 8 | 4 | fsm, timeline, grid, array |
| CAO | 5 | 8 | 4 | dag (authored), timeline, grid, array |
| Reference (Algorithms/DS seed) | 1 (RB tree) | — | — | tree |

Every P0/P1 above is covered by the six renderers; none needs a
seventh. Datapath (CAO Wave 2) is the only authored-graph asset of
real size.

## Future subjects — how the layer looks before anything is built

When a subject enters `data/subjects/<id>.subject.json`
(alongside its questions/guides per
`docs/content-pipeline/adding-a-subject.md`), the same change adds
**one spec file** — `docs/visualizers/subjects/<id>.md` — filled
from the template, reviewed against docs 01–03 rules, *before* any
visualizer code. The spec must state, per chapter:

1. **Visualizable?** (yes/no + why) — prose-only chapters say so.
2. **Shape class** (tree/dag/timeline/grid/fsm/array/static) and the
   intended **poster** (if a `fence.tsx` diagram should exist first).
3. **Operations** students perform (the input bar contract).
4. **Step kinds + narration templates** (doc 03 §4 rules).
5. **Invariants** to chip-check and to fuzz.
6. **Priority wave** and estimated trace lengths.

Worked anticipations (to be validated against the real syllabus
when each subject lands — **not** commitments):

| Future subject | Expected first visualizers | Machine family | Renderer |
|----------------|----------------------------|----------------|----------|
| Algorithms | RB tree (doc 03, the reference), BFS/DFS, Dijkstra, sorting bars, divide-&-conquer recursion tree | tree / dag / timeline / array | tree, array |
| Data Structures | BST, AVL, heap, hashing (open addressing probe sequence!), linked-list ops | tree / grid / array | tree, grid |
| (any later subject) | per its own filled spec | per doc 01 §9 families | existing six |

Note the hashing row: **open-addressing probe sequences** are a
natural GridRenderer citizen — the spec template forces the author
to think in ops+steps from day one, which is what stops every
subject from inventing its own player UI.

## Registration checklist (per subject, mirrors adding-a-subject.md)

- [ ] **Source inventory complete** (template §0): syllabus txt, textbook
      **edition**, lecture + lab PDFs, study-guide sources, question bank;
      txt↔JSON discrepancies listed (follow the txt — doc 01 §0)
- [ ] Every visualizer definition carries its §0 source-fidelity table
      (parameters/naming verbatim from prof sources; deviations logged)
- [ ] `docs/visualizers/subjects/<id>.md` spec merged (template §1–6)
- [ ] syllabus chapters referenced by `chapterId` exactly as in
      `data/subjects/<id>.subject.json` (no parallel numbering)
- [ ] posters added to `fence.tsx` where the spec calls for them
      (static layer first — cheap coherence anchor)
- [ ] one `subjects/<viz-id>/` folder per visualizer: machine,
      narration text, pseudocode, invariants, presets, page, tests
- [ ] registry rows (id, subjectId, chapterId, renderer, ops schema)
- [ ] sidebar/gallery appear automatically via the registry — no
      nav edits per subject, ever
- [ ] E2E spec per visualizer (doc 01 §10.5)
- [ ] question-bank fence deep-links added in the same change-set
      as each visualizer ships (doc 01 §12) — questions are the
      traffic driver; guessing is not a launch plan
