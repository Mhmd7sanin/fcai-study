# Question Bank & Professor-Style Generation

**Subject:** Computer Architecture and Organization (`coa`, CS331)
**Date:** 2026-12-29
**Status:** Implemented — bank version 2, 126 questions

---

## 1. Sources & Rules

- **Textbook is primary:** Patterson & Hennessy, *Computer Organization and Design: The
  Hardware/Software Interface* (5th ed., 1024 pp). The vast majority of authored questions
  cite a textbook section (and page where verified).
- **Historical exams are the style reference:** all 7 finals (2009–2017) and both 2026
  midterm parts were transcribed verbatim (`data/extraction/coa/exam-transcriptions.md`);
  their questions live in the bank with `source.type: "historical_exam"`, `source.examRef`,
  `source.filename` and `source.examQuestion`.
- **Scope discipline:** only syllabus sections are used (ch1 1.1–1.13; ch2 2.1–2.14 minus
  2.8/2.9; ch4 4.1–4.10; ch5 5.1–5.5). Sections 2.8/2.9 are excluded; ch1 §1.12–1.13 are
  historical notes/exercises and are exempt from the coverage requirement.
- **No fabrication:** printed marks, dates and page numbers are copied from the source;
  where a scan was illegible the transcription says so (2013 Q5 prompt inferred). Questions
  are never invented for exams that do not exist; generated papers rebuild the professor's
  structure from the bank at runtime.
- **Separate from student data:** the bank is static content (`data/questions/coa/`), never
  written to IndexedDB.

---

## 2. Professor-Style Analysis

| Pattern | Evidence | How it is reproduced |
|---|---|---|
| Written-answer papers only | Every historical paper has essay-style questions with printed marks; no MCQ | Historical exams reference only `essay` questions; mocks pick essays ≥ 5 marks |
| Timing | Finals 2 hours, midterms 60 minutes | Exam definitions and mock templates use the same durations |
| Recurring themes | Amdahl/performance reasoning, C↔MIPS translation, binary/hex/decimal machine code, single-cycle datapath & control, pipeline hazards/tables, cache/memory hierarchy, multi-cycle rationale | Mock template slots map 1:1 to these themes |
| Multi-part questions | e.g. Final 2009 Q4 (a/b/c with 6/6/3 marks) | Preserved as separate questions per part (each with its own marks/source ref) where the paper marks parts separately |
| Duplicate paper | 2012.pdf = 2011 paper | `final-2012` is `duplicateOf: "final-2011"` and shares question ids |
| Book-anchored questions | Papers ask to "check Figure 5.24 on page 314" | Source refs include textbook filename + page/section |

### Mock templates (`data/exams/coa/index.json`)

| Template | Duration | Slots (topics) |
|---|---|---|
| `final` — Final-style paper | 120 min | Performance & parallelism (`performance`); MIPS assembly (`mips-assembly`); Machine code & encoding (`machine-code`); Pipelining & hazards (`pipeline-hazards`); Caches & memory hierarchy (`cache-memory`); Datapath & control (`datapath-control`) |

Predefined mocks `mock-001..005` use template `final` with seeds 1001–1005 and
`questionIds: []` — their papers are generated at runtime (same code path as builder mocks).

---

## 3. Bank Composition (`bank.json`, version 2, 126 questions)

| By type | Count | | By chapter | Count | | By source type | Count |
|---|---|---|---|---|---|---|---|
| mcq | 50 | | ch1 | 27 | | textbook | 85 |
| msq | 11 | | ch2 | 38 | | historical_exam | 37 |
| true_false | 11 | | ch4 | 37 | | reframed | 4 |
| essay | 54 | | ch5 | 24 | | lab / lecture / new | 0 |

Historical questions cover all 8 distinct papers: final-2009 (6), final-2011 (7, shared by
final-2012), final-2013 (5), final-2014 (5), final-2016 (3), final-2017 (4),
midterm-2026-p1 (4), midterm-2026-p2 (3). Essay questions with ≥ 5 marks: 53, spread across
`performance` (14), `mips-assembly` (14), `machine-code` (10), `datapath-control` (10),
`pipeline-hazards` (7), `cache-memory` (7), `concepts` (4), `locality` (4),
`isa-fundamentals` (2).

### ID conventions

| Kind | Example | Rule |
|---|---|---|
| Authored by chapter | `coa-ch1-001` … | `coa-<chapter>-<seq>` |
| Historical (finals) | `coa-f09-q1` | `<yy>` two-digit year + `q<n>` |
| Historical (midterms) | `coa-m26a-q1` | `m26` = 2026, `a`/`b` = part 1/2 |

### Topic vocabulary (used by the mock generator)

`performance`, `mips-assembly`, `machine-code`, `pipeline-hazards`, `cache-memory`,
`datapath-control`, `isa-fundamentals`, `locality`, `concepts` — declared per subject in
`generation.topicVocabulary` in `data/exams/<id>/index.json` (the validator reads it from
there; topics outside it produce a warning). Every question carries at least one.

### Field conventions

- **MCQ/MSQ options:** ids `a`, `b`, `c`, …; `correctOptionIds` length 1 for MCQ, ≥ 2 for
  MSQ; MSQ supplies `optionExplanations` for every option id.
- **True/False:** options `[{id:"true",text:"True"},{id:"false",text:"False"}]`;
  `correctOptionIds` is `["true"]` or `["false"]`.
- **Essay:** `modelAnswer` (Markdown), `markingScheme` whose marks sum to `marks`,
  `commonMistakes` (≥ 1), optional `timeLimitMinutes` guidance.
- **Source refs:** `textbook` + filename + section (+ page where verified), `lecture` +
  `lectureRef`, `historical_exam` + `examRef` + `examQuestion` + filename, `reframed` notes
  the originating section/figure.
- **Context:** optional `context: { code, codeLanguage: "mips" | "c" }` for code blocks
  (MIPS snippets, C programs) rendered in a monospace block.

### Part files (`data/questions/coa/parts/`)

`authored-ch1.json`, `authored-ch2.json`, `authored-ch4.json`, `authored-ch5.json`,
`historical-a.json`, `historical-b.json`, `historical-c.json`. `assemble.ts [subjectId]` merges all
parts for that subject (or every available subject), rejects duplicate ids, sorts by id and rewrites `bank.json` (version from the subject record) before running
the validator with `--coverage`. Edit parts first, then run `assemble.ts` — never hand-edit
`bank.json`. See `updating-subject-content.md`.

---

## 4. Seeded Mock Generation

Implemented in `web/src/lib/mocks.ts` (+ `web/src/lib/seed.ts`):

1. **Scope pool:** full subject, one chapter, or one lecture (`poolForScope`).
2. **Deterministic PRNG:** `mulberry32(hashSeed("<seed>|<templateId>|<scopeKind>|<scopeId>"))`
   where `hashSeed` is FNV-1a 32-bit. Same seed + template + scope + bank version → identical
   paper and order.
3. **Per-slot selection** (used ids excluded; deterministic seeded shuffle):
   - **Objective slots** (`kind: "mcq" | "true_false"`, `count: N`): pick N type-matched
     questions overlapping the slot topics. The OS template uses two such slots
     (20 T/F + 20 MCQ/complete = 20 objective marks, matching the syllabus's 15–20).
   - **Essay slots** (default, one question each), first non-empty tier wins:
     1. essay, marks ≥ 5, topic overlap with slot topics;
     2. essay, topic overlap;
     3. any question, topic overlap;
     4. any essay ≥ 5 marks;
     5. remaining pool sorted by marks desc, id asc.
   The CAO template is six essay-only theme slots (its real finals are all-essay); the OS
   template is 2 objective slots + 6 essay theme slots (its real finals mix objectives and
   written problems). The per-subject `exam-structure.json` records the paper each mirrors.
4. **Output:** `MockPaper { templateId, seed, slots[{label, topics, questionId, fallback}],
   questionIds, totalMarks, missingSlots }`. Slots filled below tier 1 are marked
   `fallback` and the UI/preview warns.
5. **Persistence:** builder “Start…” creates a `practice`- or `simulation`-origin session and
   a `GeneratedExamRecord` (`gen-…`) in Dexie storing template, seed, scope, `questionIds`,
   `bankVersion`; predefined mocks (`mock-001..005`) regenerate from their seed on demand.
6. **Session creation:** mock sessions use the template's `durationMinutes` for timed
   simulations; the scope label is stored on the session (`scopeLabel`).

Coverage matrix (`coverage-matrix.json`) lists per chapter/section the status
(`covered` / `gap` / `excluded`), question ids and concepts, so bank growth can be audited.

---

## 5. Growing the Bank

1. Add/extend questions in the matching `parts/*.json` (reuse the topic vocabulary).
2. `npx tsx scripts/question-processing/assemble.ts` (assembles + validates + writes
   coverage).
3. `npm run validate:content` (cross-dataset checks) and `npm test` in `web/` (content test
   guards the synced registry).
4. Bump `questionBankVersion` in `data/subjects/<id>.subject.json` and
   `data/exams/<id>/index.json` together whenever the
   bank changes; generated papers record the version they were built with.

See `validation-rules.md` for the exact rules enforced.
