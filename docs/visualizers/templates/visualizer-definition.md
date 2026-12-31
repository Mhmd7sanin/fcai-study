# Template — Visualizer Definition (copy to `subjects/<viz-id>/SPEC.md` or keep in the subject spec)

> The per-visualizer contract. Every visualizer ships with this
> filled in. Normative rules: `../01-core-engine-architecture.md`
> (§§4–7, 10–11) and narration rules in `../03-reference-red-black-tree.md` §4.
> Worked example: `../03-reference-red-black-tree.md` (fill from it).

## 0. Source fidelity (MANDATORY — doc 01 §0)

Every parameter, name, and example below must trace to a prof source.
Fill this table first; an empty cell blocks implementation.

| What is taken | Source (file + section/page/slide) | Verbatim value/naming |
|---|---|---|
| Textbook + edition (in `subjects/<id>/Book/`) | | |
| Lecture(s) (prof name, file) | | |
| Lab(s) (file, worked example) | | |
| Syllabus txt scope line | `subjects/<id>/Exam syllabus.txt` | |
| Study-guide section (`scripts/.../typst/<id>/`) | | |
| Past-paper/question-bank phrasing | `data/questions/<id>/` | |

- **Parameter deviations** (caps, toy scales): value chosen vs prof value, justification (must mirror a prof/book toy example where possible):
- **Naming deviations**: none expected — if a label differs from the source wording, log it here:

## 1. Identity

| Field | Value |
|-------|-------|
| Visualizer id (`registry.ts`) | slug, e.g. `os-page-replacement` |
| Subject / `chapterId` / sections | |
| Title (gallery + page) | |
| Renderer (shape class, doc 01 §6) | tree / dag / timeline / grid / fsm / array |
| Machine family (doc 01 §9) | tree / timeline / grid / fsm / authored |
| Textbook source (algorithm + pages) | |

## 2. State & operations

- **State shape** (snapshot type `S`, fields + caps):
- **`initial()`**:
- **Operations** (input-bar contract — fields, clamps, errors):

| Op | Inputs (clamp ranges) | Mutating? | Preset sequences |
|----|----------------------|-----------|------------------|

- **Random generator**: seeding scheme + displayed seed:
- **URL serialization**: `?ops=` grammar for this machine:

## 3. Step taxonomy (the contract tests assert)

One row per step-kind the machine can emit. `weight` = playback
weight (doc 01 §1). Narration templates interpolate **values**.

| Step kind | Weight | `highlight` / pivot rule | Narration title (≤60 chars) | Narration body template | `why` (optional) | Pseudocode lines lit |
|---|---|---|---|---|---|---|
| | | | | | | |

## 4. Coloring & roles used

Which semantic roles (active/pivot/changed/match/warn/ghost) appear,
and the non-color cue paired with each (doc 01 §5):

## 5. Invariants & oracles

- `checkInvariants(state)` chips rendered live:
- Reference model for fuzz parity (e.g. `SortedSet`, textbook oracle):
- End-state-only vs every-snapshot invariants (fixup transients?):

## 6. Layout

- Layout engine + parameters (from doc 01 §7):
- Stable-id policy (what keeps its id across steps?):
- Entering/leaving element animation:

## 7. Acceptance (golden traces + E2E)

1. Golden op sequences → expected kind sequences / end states:
2. Fuzz corpus (seeds × ops, parity assertions):
3. Playwright scenario (preset → named step → narration assert):
4. Edge cases (empty, duplicate, absent, cap): expected narration-only steps:

## 8. Links

- Static poster(s) reused (`fence.tsx` ids):
- Chapter study guide:
- Sibling visualizers (shared shell/machine family):
