# Validation Rules

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Date:** 2026-12-29
**Status:** Implemented — both validators pass with 0 errors / 0 warnings on CAO

Three layers enforce content quality; all fail loudly (non-zero exit, every error listed).

| Layer | Command | Files |
|---|---|---|
| Question bank | `npm run validate:questions` (`--coverage` writes the matrix) | `scripts/question-processing/validate.ts` |
| All datasets | `npm run validate:content` | `scripts/validation/validate-content.ts` |
| App runtime / tests | `npm test` (web) | `web/src/tests/content.test.ts`, `content.test.ts` etc. |

`npm test` at the repository root runs both validators.

---

## 1. Question Validator (`validate:questions`)

Usage: `npx tsx scripts/question-processing/validate.ts [file] [--coverage]`.
Without `file` it validates `data/questions/coa/bank.json` **in bank mode** (schema +
semantic + bank-level rules + coverage). With a parts file it validates the question list
only (schema + semantic). `npm run coverage` is `validate.ts --coverage`.

### 1.1 Schema (Zod, strict)

- `QuestionSchema` per type (see `docs/architecture/content-schema.md`): base fields, MCQ/MSQ
  options and correct ids, True/False exact `true`/`false` options, essay `modelAnswer`,
  `markingScheme`, `commonMistakes`; `source` must be a valid `SourceRef`.
- `QuestionBankSchema` envelope (`subjectId`, `version`, `generatedAt`, `questions`).
- Any Zod failure is an **error** with the question index/id and path.

### 1.2 Per-question semantic rules

| Rule | Level |
|---|---|
| Duplicate question `id` | Error |
| Duplicate normalized `questionText` (code fences stripped, whitespace/punctuation normalized) | Error |
| `chapterId` exists in subject config; `lectureId` exists in subject config | Error |
| `sectionId` exists in the chapter and is **not** in `excludedSections` | Error |
| Topic outside mock-generator vocabulary (`performance`, `mips-assembly`, `machine-code`, `pipeline-hazards`, `cache-memory`, `datapath-control`, `isa-fundamentals`, `locality`, `concepts`) | Warning |
| Empty/1-char concept | Error |
| `marks > 40` (implausible) | Error |
| Objective: duplicate option ids; correct id not among options | Error |
| True/False: answer not `true`/`false` | Error |
| MSQ: fewer than 2 correct; `optionExplanations` keys ≠ option ids | Error |
| MCQ: fewer than 3 options | Warning |
| Essay: `markingScheme` marks sum ≠ `marks` (±0.01); no `commonMistakes` | Error |
| `source.type === "historical_exam"`: needs `examRef` (must exist in exams index) and `filename`; missing `examQuestion` is a warning | Error / Warning |
| `source.filename` basename matches a material's `sourceFile`; `source.page` ≤ material `pageCount` when both known | Warning / Error |
| No locator at all (`filename`, `section`, `examRef` all absent) | Error |
| `status !== "verified"` | Warning |

### 1.3 Bank-level rules (bank mode)

| Rule | Level |
|---|---|
| Every non-mock exam's `questionIds` exist in the bank; exam has ≥ 1 question | Error |
| `duplicateOf` points to a known exam and both reference the **same** question ids in order (2012 → 2011) | Error |
| Mock templates: every slot has ≥ 1 eligible essay (type `essay`, marks ≥ 5) matching at least one slot topic | Error |
| Single-topic slot with fewer than 3 distinct eligible essays (mocks would repeat across seeds) | Warning |
| Each chapter has ≥ 6 questions | Error |
| Every non-exempt section has ≥ 1 question (`ch1` §1.12 and §1.13 are exempt; sections listed in `excludedSections` are skipped) | Error |

### 1.4 Coverage matrix (`--coverage` / `npm run coverage`)

Writes `data/questions/coa/coverage-matrix.json`:

```json
{
  "subjectId": "coa", "bankVersion": 2, "generatedAt": "…",
  "totalQuestions": 126,
  "byType": { "mcq": 50, "msq": 11, "true_false": 11, "essay": 54 },
  "bySourceType": { "textbook": 85, "historical_exam": 37, "reframed": 4 },
  "chapters": [{
    "chapterId": "ch1", "title": "…", "range": "1.1–1.13", "questionCount": 27,
    "sections": [{ "id": "1.1", "title": "…", "status": "covered",
                   "questionCount": 3, "questionIds": ["coa-ch1-001", "…"],
                   "concepts": ["…"] }]
  }]
}
```

`status` is `covered`, `gap`, or `excluded` (when listed in `excludedSections`).

---

## 2. Content Validator (`validate:content`)

Checks every dataset under `data/` plus the raw files they reference:

### Subjects
- All `data/subjects/*.subject.json` parse with `SubjectSchema`; unique `id` and `order`.
- Chapter/lecture/lab ids unique; every lecture's `chapterId` exists.
- `coming-soon` subjects skip content checks (no datasets required; none remain — both
  `coa` and `os` are `available`).
- Each available subject should have `data/exams/<id>/exam-structure.json` with matching
  `subjectId`; every id in `derivedFromExams` must exist in that subject's exam index
  (missing file is a warning, bad references are errors).
- Materials may carry `instructor` (lecture-slide author); it is free text but should match
  the source slides — the subject `professor` is the course professor/examiner and the two
  need not be the same person (COA: lectures by Dr. Laila Al-Safoury, course professor
  Dr. Ahmed Shawky Moussa).
- Mock-template slots may be typed: `kind: "mcq" | "true_false"` + `count` for objective
  sections (validated against the bank pool), defaulting to one essay ≥ 5 marks. The OS
  template uses 20 T/F + 20 MCQ/complete + 6 essay slots; CAO stays essay-only.

### For each `available` subject (`coa`)
- **Bank:** exists, parses; `bank.subjectId` matches; `bank.version` === subject
  `questionBankVersion`; unique question ids; every question's `subjectId`, `chapterId`,
  `lectureId` exist (unknown `sectionId` is a warning; unknown `chapterId` is an error);
  essay `markingScheme` sums to `marks`; objective correct ids exist; True/False ids are
  `true`/`false`; no duplicate option ids.
- **Materials:** index parses; `subjectId` matches; unique category and material ids; every
  material category exists; `text` materials have text; file materials have `url` under
  `/content/<id>/originals/` and a `sourceFile` that exists under `subjects/<id>/`; PDF
  `pageCount` (when stated) equals the real page count read with `pdf-lib`.
- **Exams:** index parses; subjectId and `bankVersion` match; unique exam ids and template
  ids; mocks have a known `templateId`, a `seed`, and **empty** `questionIds` (generated at
  runtime); historical exams have ≥ 1 question, all ids exist in the bank, and a referenced
  `materialId` exists.
- **Study guides:** index parses; unique ids; every guide's `chapterId` exists; guides exist
  for every chapter (warning otherwise); `pdfUrl` under `/content/<id>/study-guides/` and
  ending in `.pdf`; the PDF file exists in `data/study-guides/<id>/pdfs/`; its real page count
  equals the index `pageCount`.
- **Coverage matrix:** warns if missing; every bank question id appears in the matrix;
  `totalQuestions` equals the bank length.

Output summary lists subjects, validated available content, error/warning counts and exits
1 on any error.

---

## 3. App-Level Guards

- `web/src/tests/content.test.ts` (Vitest): checks the synced registry from the app's point
  of view — `coa` available / `os` available, unique well-formed questions, every chapter
  has questions, historical exams reference existing ids, mock templates and predefined
  mocks exist, materials have valid categories and files, one study guide per chapter with
  `.pdf` url.
- `web/src/lib/backup.ts`: Zod validation of imported backup files (format, version, data
  shape) before any write.
- `web/src/tests/db.test.ts`: rejects malformed/incompatible backup files.

## 4. Subject Content Rules (enforced)

Per-subject product rules live in
[`adding-a-subject.md`](adding-a-subject.md): exactly one final-style mock
template (120 min, 6 slots), exactly five predefined seeded mocks with empty
`questionIds`, and practice scoping by the subject's `organizationType`
(chapter vs lecture, following the uploaded syllabus). The content validator
fails if any available subject breaks them.

## 5. CI

`.github/workflows/ci.yml`:
- **content job:** `npm ci` (root) → `npm run validate:questions` → `npm run validate:content`.
- **web job:** `npm ci` (web) → `npm run lint` → `npm run typecheck` → `npm test` (runs sync
  then Vitest) → `npm run build` (runs copy-pdf-worker + sync, then `next build`) → install
  Chromium → `npx playwright test`.
