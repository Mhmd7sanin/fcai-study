# Visualizers — Interactive Step-by-Step Learning Layer

> **Status: ENGINE + FIRST WAVE IMPLEMENTED** (2026-12-31).
> The core engine (`web/src/features/visualizers/core/`), the
> subject-folder structure (`subjects/<subject>/<visualizer>/`),
> and five in-syllabus visualizers shipped and are test-verified:
> OS process states, CPU scheduling, paging/TLB; CAO cache mapping,
> pipeline & hazards. Documents below remain the architecture of
> record — §-references to "future" RB-tree etc. describe the next
> subjects, which will be built in exactly the same folders.
>
> Authored 2026-12-31 · Stack evidence pulled live from npm registry,
> GitHub API, and the skills ecosystem on that date (see
> [`02-stack-evaluation.md`](./02-stack-evaluation.md) and
> [`08-skill-inventory.md`](./08-skill-inventory.md)).

## The idea in one paragraph

FCAI Study today teaches with **static posters** (study-guide PDFs,
sidebar materials) and **static diagrams** embedded in question
explanations (`web/src/components/ui/diagram/fence.tsx`: `coa-pipeline`,
`os-cpu-scheduling`, `coa-cache`, …). A visualizer is the next layer:
the student performs an operation ("insert 42", "delete the root",
"run FCFS on these processes"), and the app plays the process back
**like a small video** — slowly, one meaningful step at a time —
with the visual state changing (nodes moving, recoloring, rotating),
a plain-language **explanation under the visualizer for every step**,
and full player controls (play/pause, step forward/back, scrub,
speed). The same engine must serve every current and future subject
(Algorithms, Data Structures, OS, CAO, …) without redesign.

## Reading order

| # | Document | What it answers |
|---|----------|-----------------|
| 1 | [`01-core-engine-architecture.md`](./01-core-engine-architecture.md) | The core engine: step model, player, renderers, explanation system, folder structure, integration with the existing site |
| 2 | [`02-stack-evaluation.md`](./02-stack-evaluation.md) | Which libraries, decided from live registry/GitHub evidence — and which popular ones were rejected and why |
| 3 | [`03-reference-red-black-tree.md`](./03-reference-red-black-tree.md) | The reference visualizer, specified step-by-step (insert / delete / search, every recolor & rotation case, narration texts, test cases) |
| 4 | [`04-os-visualization-map.md`](./04-os-visualization-map.md) | Every OS chapter (Silberschatz Ch 1, 2, 3, 5, 6, 8, 9) mapped: what to visualize, priority, inputs/outputs |
| 5 | [`05-coa-visualization-map.md`](./05-coa-visualization-map.md) | Every CAO chapter (P&H Ch 1, 2, 4, 5) mapped the same way |
| 6 | [`06-subject-coverage-matrix.md`](./06-subject-coverage-matrix.md) | Master matrix: both shipped subjects + future-subject onboarding (Algorithms/DS first) |
| 7 | [`07-implementation-roadmap.md`](./07-implementation-roadmap.md) | Vertical-slice sprint plan (engine spine first), quality gates, risks |
| 8 | [`08-skill-inventory.md`](./08-skill-inventory.md) | Agent skills fetched from GitHub for this feature + candidates, with install commands |
| — | [`templates/subject-visualizer-spec.md`](./templates/subject-visualizer-spec.md) | **The per-subject layer template**: fill one in for every new subject before building its visualizers |
| — | [`templates/visualizer-definition.md`](./templates/visualizer-definition.md) | **The per-visualizer contract**: every visualizer definition must fill this in |

## The three layers (how a visualizer relates to the existing site)

```
Layer 3  INTERACTIVE PLAYER   NEW. Student-driven: type an operation,
         (docs/visualizers/)  press play, scrub steps, read narration.
                              ← this blueprint

Layer 2  STATIC DIAGRAMS      EXISTING. Poster diagrams inside question
                              explanations (fence.tsx: ```visual, ```gantt,
                              ```memmap). Unchanged; the player deep-links
                              to them and they deep-link to the player.

Layer 1  CONTENT              EXISTING. Syllabus chapters, question bank,
                              study guides. Visualizers key off the same
                              chapter ids (data/subjects/<id>.subject.json).
```

## Non-negotiable design rules (summary — rationale inside)

1. **Pure domain machines, zero React.** Every visualizer's logic is a
   pure TypeScript module: `state + operation → ordered steps[]`.
   Steps carry immutable state snapshots, so scrubbing backwards is
   free and every trace is unit-testable without a browser.
2. **One player, many renderers.** The transport/narration/speed/scrub
   UI is built once. Each visualizer plugs in a *renderer* chosen by
   shape class (tree, DAG, timeline, grid, state machine) — never by
   subject. Subjects differ in their machines, not in the engine.
3. **Narration is data, authored per step-kind.** Every step renders
   its explanation from the machine (templated with the actual values:
   "Rotate left at 30 — its right child 50 takes its place"), plus an
   optional pseudocode line to highlight. No step may be silent.
4. **Color means something, and never alone.** Highlights use the
   existing site tokens (`navy`, `rust`, `moss`, `gold` + subject
   accent) with semantic roles, always paired with a label/icon/shape
   change so color-blind students lose nothing.
5. **Static-export native.** No backend, no new runtime. Traces are
   computed in the browser; an operation sequence fits in the URL
   (`?ops=insert:10,insert:20,delete:10`) so any visualization is
   shareable and bookmarkable.
6. **Lazy everything.** Visualizer routes load on demand
   (`next/dynamic`); the home/exam bundles must not grow. Motion and
   layout libraries live only inside visualizer chunks.
7. **Every file < 150 lines, one feature per folder** — inherited from
   the project architecture rules (`docs/architecture/folder-structure.md`).
