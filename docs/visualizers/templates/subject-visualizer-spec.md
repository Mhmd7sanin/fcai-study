# Template — Subject Visualizer Spec (copy to `docs/visualizers/subjects/<subject-id>.md`)

> Fill this in **before** writing visualizer code for a new subject.
> One file per subject. Reference examples: filled OS/CAO content
> lives in `../04-os-visualization-map.md` / `../05-coa-visualization-map.md`
> (backfill into `subjects/<id>.md` per doc 07); the reference
> visualizer spec is `../03-reference-red-black-tree.md`.
> Rules referenced below are in `../01-core-engine-architecture.md`.

## 0. Subject source inventory (MANDATORY — doc 01 §0)

Complete this inventory **before** mapping chapters. The visualizers
must mirror these sources — parameters and naming verbatim.

| Source | Location in repo | Edition / author / notes |
|---|---|---|
| Syllabus txt (prof's own list) | `subjects/<id>/Exam syllabus.txt` | authoritative scope |
| Textbook PDF | `subjects/<id>/Book/` | **record the edition** — examples differ per edition |
| Lecture/chapter slides | `subjects/<id>/lectures/` or `chapters/` | prof name(s) |
| Labs | `subjects/<id>/labs/` | worked parameters students train on |
| Subject JSON | `data/subjects/<id>.subject.json` | chapters/lectures cross-check; flag txt↔JSON discrepancies |
| Study guides | `scripts/study-guide-generation/typst/<id>/` | prof-aligned worked examples |
| Question bank | `data/questions/<id>/` | exam phrasing + parameter ranges |

Known txt↔JSON discrepancies for this subject (follow the txt):
-


| Field | Value |
|-------|-------|
| Subject id (file in `data/subjects/`) | e.g. `algorithms` |
| Course code / name / professor | |
| Textbook + chapter numbering source | |
| Syllabus chapters in scope (`chapterId`s, verbatim) | |

## 2. Chapter-by-chapter visualization necessity

For **every** syllabus chapter — including "no viz needed" rows.
Legend: type **A** animated poster · **B** step-player · **C** calculator/explorer · **—** static is enough.

| Chapter (`chapterId`) — title | Sections | Visualizable? | Type | Priority (P0/P1/P2/—) | One-line justification |
|---|---|---|---|---|---|
| | | | | | |

## 3. Shape & renderer plan

| Shape class needed (tree/dag/timeline/grid/fsm/array/static) | Existing renderer? | New renderer required? (justify, doc 01 §6) |
|---|---|---|

## 4. Per-visualizer contracts

One filled `visualizer-definition.md` per planned visualizer,
linked here. Summary table:

| Visualizer id | Chapter | Operation(s) students perform | Machine family (doc 01 §9) | Renderer |
|---|---|---|---|---|
| | | | | |

## 5. Narration & pseudocode sources

- Textbook pseudocode listing(s) to mirror (edition + pages):
- Narration voice notes (terminology students already use):
- Invariant oracles available for fuzz tests (reference model):

## 6. Cross-links

- Study guides this subject's visualizers link back to:
- Visualizers in **other** subjects sharing vocabulary (e.g. TLB↔cache):
- Existing `fence.tsx` posters this subject reuses / must add:

## 7. Caps & accessibility notes

- Max sizes (nodes/processes/frames) and input clamps:
- Reduced-motion / SR announcement specifics beyond doc 01 §11:

## 8. Build waves

| Wave | Visualizers (sprint targets from doc 07 template) |
|---|---|
| Wave 1 | |
| Wave 2 | |
| Later | |
