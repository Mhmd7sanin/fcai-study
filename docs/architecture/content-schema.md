# Content Schema (Zod)

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Source of truth:** `scripts/shared/schema.ts` (Zod 4)
**Date:** 2026-12-29
**Status:** Implemented

---

## 1. Philosophy

- Every content structure is validated before it is accepted; invalid content fails the
  pipeline (non-zero exit), never gets skipped silently.
- Strict objects (`.strict()`) reject unknown fields so typos surface during validation.
- The question schema is a discriminated union on `type`.
- Runtime types in the web app mirror these shapes (`web/src/lib/types.ts`, verified by
  `web/src/tests/content.test.ts`).

Run validation with:

```bash
npm run validate:questions     # bank (or a parts file) + semantic/coverage rules
npm run validate:content       # all datasets, files, PDFs and the coverage matrix
```

---

## 2. Question schema (`QuestionSchema`)

### Shared base fields

| Field | Rule |
|---|---|
| `id` | `/^[a-z0-9][a-z0-9-]+$/`, unique in the bank |
| `subjectId` | non-empty string |
| `chapterId` | `z.enum(["ch1", "ch2", "ch4", "ch5"])` (CAO chapters) |
| `lectureId`, `sectionId` | optional non-empty strings |
| `topics` | string array, min 1 (vocabulary checked semantically) |
| `difficulty` | `easy` \| `medium` \| `hard` |
| `marks` | positive number |
| `questionText` | min 10 characters (Markdown / GFM) |
| `context` | optional `{ code, codeLanguage? }` strict object |
| `explanation` | min 10 characters |
| `source` | `SourceRefSchema` (below) |
| `concepts` | string array, min 1 |
| `status` | `verified` \| `needs_review` |
| `createdAt`, `updatedAt` | date strings (min length 10) |

`SourceRefSchema` (strict): `type` ∈ `historical_exam | textbook | lab | lecture | reframed |
new`, plus optional `filename`, `page` (positive int), `examRef`, `examQuestion`,
`lectureRef`, `section`, `note`.

### Type-specific fields

| Type | Fields |
|---|---|
| `mcq` | `options` ≥ 2 `{id, text}`; `correctOptionIds` exactly 1 |
| `msq` | `options` ≥ 3; `correctOptionIds` ≥ 2; `optionExplanations` record of non-empty strings |
| `true_false` | `options` exactly 2 with ids `true`, `false` (in that order); `correctOptionIds` exactly 1 |
| `essay` | `modelAnswer` ≥ 20 chars; `markingScheme` ≥ 1 `{criterion, marks>0}`; `commonMistakes` ≥ 1; optional `timeLimitMinutes` positive int |

`QuestionBankSchema`: `{ subjectId, version (positive int), generatedAt, questions (≥ 1) }`,
strict.

---

## 3. Subject schema (`SubjectSchema`)

Strict object: `id`, `status` (`available` | `coming-soon`), `order` (positive int), `name`,
`shortName`, optional `courseCode`, `description`, `academicYear`, `semester`,
`departmentId`, `organizationType` (`lecture` | `chapter` | `mixed`), optional `professor`,
optional `icon` (`cpu` | `layers` | `book` | `terminal` | `database` | `network`), optional
`accent` (`navy` | `rust` | `moss` | `gold`), `examSchedule` (strict: `examDate` string or
null, optional `examEnd` string or null, `timezone`, `label`, optional `slot`, `source`),
optional `syllabus` `{source, summary}`, `chapters` (each strict: `id`, `number`, `title`,
`range`, `sections[{id,title}]`, optional `excludedSections`), `lectures`
`{id, title, chapterId}`, `labs` `{id, title}`, `questionBankVersion` (positive int).

---

## 4. Other datasets

Validated in `scripts/validation/validate-content.ts` with local Zod schemas:

- **Materials index:** `{ subjectId, categories[{id, title, description?}], materials[] }`;
  each material has `id`, `title`, `category`, `kind` (`pdf` | `image` | `text`), optional
  `url`, `sourceFile`, `text`, `pageCount`, `chapterIds`, `lectureId`, `chapterId`,
  `examRef`, and `instructor` (lecture-slide author when it differs from the subject professor).
- **Exams index:** `{ subjectId, bankVersion, exams[], mockTemplates[], generation? }`; each exam has
  `id`, `title`, `group`, `durationMinutes`, `questionIds`, optional `materialId`,
  `templateId`, `seed`; each template has `id`, `title`, `description`,
  `durationMinutes`, `slots[{topics[], label, kind?: "essay"|"mcq"|"true_false", count?}]` (≥ 1).
  Essay slots draw one essay ≥ 5 marks; objective slots draw `count` questions of their `kind`.
- **Exam structure spec:** `data/exams/<subject>/exam-structure.json` — the real paper
  sections, item counts, marks and durations (plus the mock-blueprint mapping);
  `derivedFromExams[]` must reference exams in the index. This is the per-subject answer to
  "what does the real exam look like" and intentionally differs between subjects
  (CAO finals are all-essay; OS finals mix T/F, MCQ, problem-MCQ and written questions).
- **Study guides index:** `{ subjectId, guides[] }`; each guide has `id`, `title`,
  `chapterId`, `sectionRange`, `description`, `pdfUrl`, `pageCount`.
- **Coverage matrix:** `{ totalQuestions, chapters[].sections[].questionIds }` checked for
  consistency with the bank.
- **Explanation markdown:** explanations/model answers are GFM; fenced blocks
  `visual` (named diagram preset), `gantt`, `memmap`, `bits` are rendered as native diagrams
  by `web/src/components/ui/diagram/` instead of code blocks.

Full rule list (uniqueness, references, coverage, templates): `docs/content-pipeline/validation-rules.md`.

---

## 5. Runtime validation

- `web/src/lib/backup.ts` validates imported backup files with Zod (`format` ===
  `"qb-student-backup"`, `formatVersion` === 1, shape of every table array) before writing.
- `web/src/tests/content.test.ts` re-checks the synced registry: unique question ids, valid
  exam references, mock templates present, material/guide files present.
- Student records are written by the app itself through typed helpers; no user-supplied
  content is executed or rendered as HTML (`react-markdown` with raw HTML disabled).
