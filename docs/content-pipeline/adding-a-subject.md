# Adding a Subject — Content Rules

Checklist for every future subject. These rules are product decisions, not
suggestions; the content validator (`npm run validate:content`) and the web
tests fail if they are broken.

## 1. Subject record (`data/subjects/<id>.subject.json`)

- `organizationType` must match how the uploaded syllabus file is written:
  - `"chapter"` — syllabus is organized by chapters (e.g. CAO:
    "whole ch1, ch2 till 2.14, ch4 till 4.10, ch5 till 5.5").
  - `"lecture"` — syllabus is organized by lectures.
  - `"mixed"` — only while the subject has no published content yet.
- Keep `chapters[]` / `lectures[]` in the record consistent with the syllabus
  scope actually covered by materials and questions.

## 2. Practice scope follows the syllabus organization

The practice hub and the sidebar practice entry show **one** scoping axis,
chosen by `organizationType`:

- `chapter` → practice by chapter only ("By Chapter" in the sidebar).
- `lecture` → practice by lecture only ("By Lecture").
- `mixed` → both sections.

Do not hardcode "By Chapter or Lecture". Routes for both scopes
(`/practice/chapter/<id>/`, `/practice/lecture/<id>/`) keep working for deep
links from guides and materials.

## 3. Mock exams — five predefined, final-style only

In `data/exams/<id>/index.json`:

- Exactly **one** mock template: `id: "final"`, 120 minutes, 6 slots whose
  `topics` come from the generator vocabulary. There is no midterm template;
  the mock builder only generates final-style papers.
- The final-style template is **modelled on the professor's uploaded final
  exam(s) for this subject** — derive the slot topics, question count,
  duration and mark pattern from those papers (Original Materials + the
  exams index), so predefined and generated mocks resemble the real finals.
  Record them in `generation.sourceExamIds` (plus `generation.topicVocabulary`
  and any `generation.deviationNote`); the validator checks the template
  duration against those source finals. Later format changes follow
  [`updating-subject-content.md`](updating-subject-content.md).
- If this subject's finals differ from that standard pattern (different
  question count or marks, only one final uploaded, scope exclusions, …),
  do not guess: the differences will be written in the subject's syllabus
  file — follow the syllabus and record the deviation in the template.
- Exactly **5 predefined mocks** (`mock-001` … `mock-005`), each
  `group: "mock"`, `templateId: "final"`, a unique numeric `seed`, and
  `questionIds: []` (papers are generated at runtime from the seed —
  never store generated question ids).
- Generated papers a student builds in the browser are stored locally
  (IndexedDB `generatedExams`) with template + seed + scope + bank version;
  they are not committed content.
- The shared exam-companion pipeline generates a PDF for every indexed
  historical exam and each of these fixed seeded mocks. Browser-created mocks
  are intentionally excluded because they have no fixed exam-index record.
  Follow [Exam Companion PDFs](exam-companion-pdfs.md); no subject-specific
  PDF/UI branch is needed.

Counts shown in the UI (sidebar group counts, "N ready mocks" tile) are
computed from this file — never hardcode them in components.

## 4. Original materials — viewer button and fit-width zoom

- Every material card in the materials index has an explicit
  **"Open in viewer"** button linking to the embedded viewer route
  (`/subjects/<id>/materials/<materialId>/`). The raw file stays available
  as a secondary "Original file" action.
- The embedded PDF viewer (`web/src/features/viewer/pdf-viewer.tsx`) must
  always open **fit-to-width** (`zoom.defaultZoomLevel: "fit-width"`, plus an
  explicit fit-width request when a document opens) so pages are readable on
  phones/tablets without manual zooming. Never regress this to automatic/100%.

## 5. Responsive design is a release requirement

Most students use phones/tablets. Before shipping a subject or UI change:

- No horizontal scrolling at 375px and 768px on any route (home, workspace,
  materials + viewer, guides, exams, mocks + builder, practice hub + scope,
  saved, take, results).
- Sidebar collapses to the drawer with the sticky blurred header
  (breadcrumb + countdown must fit without squeezing).
- The exam runner keeps the question palette collapsible on small screens,
  tables/code scroll inside their containers, and dialogs fit
  `calc(100vw - 2rem)`.
- Verify with a real device-width pass (e.g. Playwright at 375×667 and
  768×1024: assert `scrollWidth <= innerWidth` per route and screenshot the
  take/results screens).

## 6. No orphan materials — required integration sweep

The workflow above applies to every subject, and the same rule applies after
that subject is published: a source is not integrated merely because its file
is visible in Original Materials. Review each source against the subject's
configuration, material catalog, questions and coverage, exams/mock
provenance, guides, routes, tests, and count documentation. Update every
dependent surface; explicitly record “reviewed — no change” for areas that
are not affected.

- New exams need transcription/provenance, canonical questions with worked
  answers and chapter/lecture tags, exam-index membership, relevant guide
  updates, and a check of exam-format/generation metadata.
- New lectures, labs, or textbook sections need correct chapter/lecture
  associations and descriptions, review of assessed concepts and practice,
  and updates to the affected guides.
- Schedule or syllabus changes need matching subject configuration, scope,
  coverage, and tests.
- New or changed guides need rebuilt PDFs and matching index metadata/page
  counts.

Use the full [subject-content update playbook](updating-subject-content.md)
for each change. Do not create duplicate questions just to mirror a source in
every chapter; make the source discoverable through the relevant learning
flows and record deliberate exclusions.

## 7. Then sync and validate

1. Root: `npm run inventory -- <id>` when raw sources change, then `npm run
   coverage` and rebuild changed Typst outputs. Run
   `npm run build:exam-companions` to create the indexed historical/fixed-seed
   PDFs and refresh their generated manifest.
2. Root: `npm run validate:questions` and `npm run validate:content`. The
   content validator checks companion PDFs and manifest freshness.
3. `npm run sync` (root) — regenerates `web/src/content/*` and
   `web/public/content/*`. Never edit synced output by hand.
4. Web: `npm run lint`, `npm run typecheck`, `npm test`, `npm run build`, and
   `npm run test:e2e`.
5. Verify the built materials, exam, companion PDF, guide, and relevant practice routes.
   Update counts in `README.md` and `docs/implementation/progress.md` if they
   changed.
