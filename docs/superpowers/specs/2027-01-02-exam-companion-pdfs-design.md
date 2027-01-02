# Exam Companion PDFs — Design

**Status:** Approved by owner — implemented and verified  
**Date:** 2027-01-02

## Intent

Give students a review-ready alternative when they do not have time to take an
exam in the site. Each published exam should have a polished PDF containing the
paper's questions, answers, and complete explanations, with diagrams where the
canonical content already provides them. A student should be able to open it
from the exam setup page beside the original-paper link.

The workflow must be generic across subjects: implement it for OS and COA now,
and make future indexed subjects use the same pipeline rather than creating a
new PDF template or UI for each subject.

## Goals

- Generate one Typst-built companion PDF for every historical exam and every
  fixed seeded mock in an available subject's exam index.
- Resolve historical questions in the exact order in `questionIds`. Resolve
  fixed mocks with the same template, seed, bank version, and question-selection
  logic used by the app.
- Show the full prompt, context/code, all options where applicable, the correct
  option(s) or essay model answer, marking guidance, and the complete
  explanation.
- Preserve Markdown structure used by the banks, including headings, lists,
  emphasis, links, inline/code blocks, tables, and math.
- Render every currently used named visual and structured diagram fence in
  Typst. Never silently drop an unknown diagram; fail with a useful build error.
- Add one reusable action to the shared exam setup UI. The action opens the
  companion PDF for both historical and fixed seeded exams.
- Document the data, build, validation, and publishing workflow for future
  subjects.

## Non-goals

- Rewriting, fact-checking, or inventing any question, answer, or explanation.
- Replacing or modifying original exam papers.
- Exporting arbitrary student-created mocks from IndexedDB. Those papers do not
  have a fixed question set or a static exam-index record; supporting them would
  require a separate client/server export feature.
- Adding new explanatory diagrams that are not present in canonical question
  content.
- Requiring Typst in the web deployment/build environment.

## Current constraints and findings

- OS currently has 8 historical exams and 5 fixed seeded mocks. Its historical
  questions have answer representations and explanations; answer provenance is
  mixed, so not every answer may be presented as an official key.
- COA currently has 9 historical exams and 5 fixed seeded mocks. Its historical
  questions and generated mock questions have model answers and explanations.
  COA Final 2012 intentionally reuses Final 2011 question records.
- Together, the current indexes contain 27 fixed exam records. Mock records
  intentionally have empty `questionIds`; their paper is generated at runtime.
- The canonical bank stores GFM Markdown and named `visual`, `gantt`, `memmap`,
  and `bits` fences. Current diagrams are React renderers and cannot be embedded
  in a Typst PDF directly.
- The app is a static export. Deployment does not install Typst. Generated,
  tracked PDFs must be copied into `web/public/content/` by content sync.
- `web/src/features/exams/exam-setup.tsx` is shared by historical and mock
  routes. Its sidebar currently links the original paper when a `materialId`
  exists.

## Approaches considered

1. **Shared data-driven Typst pipeline — selected.** Read exam indexes and
   canonical banks, resolve each fixed paper, generate a Typst document from a
   shared layout, and compile one PDF per exam. This avoids hand-maintaining
   dozens of documents and scales to future subjects. It requires a careful
   Markdown-to-Typst adapter and dedicated Typst diagram implementations.
2. **Hand-authored Typst file for each exam.** This permits bespoke treatment
   per paper, but duplicates content and makes new exams/subjects require
   repeated authoring and wiring. It does not fit the requested future workflow.

The selected approach is option 1. The exact PDF layout, parser choice, and
diagram drawing primitives are implementation details, provided they meet the
content and quality requirements below.

## Proposed design

### Build and artifact layout

Add a root command `npm run build:exam-companions` backed by a dedicated
pipeline under `scripts/pdf-generation/`. It scans each available subject's
exam index and bank, resolves historical and fixed seeded exam contents, and
compiles each exam with Typst. Reuse the app's mock-selection logic; if needed,
extract it into a shared module rather than duplicating the algorithm.

Use a predictable output convention, with no hand-maintained PDF URL on each
exam:

```text
Source PDF:    data/exam-companions/<subject>/pdfs/<exam-id>.pdf
Published URL: /content/<subject>/exam-companions/<exam-id>.pdf
```

Keep generated PDFs in canonical `data/`, like study-guide PDFs. The generator
should also write a manifest recording the source fingerprint for each output
(exam metadata, resolved question IDs/content, bank version, and generator
version). The content validator should fail when an expected PDF is missing or
stale. Deployment sync copies these PDFs to `web/public/content/`; normal web
builds do not invoke Typst.

The generator should be idempotent and report each subject/exam built or the
exact reason it failed. Unknown question references, missing answer fields,
unhandled Markdown constructs, and unsupported diagram IDs must fail clearly,
not create a partial document that looks complete.

### PDF content and reading layout

Each PDF should be a self-contained study document with:

- A title page/header showing subject, exam title/date, duration, question
  count, total marks when available, and mock seed/bank version for fixed mocks.
- Bookmarks/outline and page numbering for navigation.
- Clearly separated, numbered questions with marks and section labels where
  available.
- Each question's full text and context, preserving code, tables, formulas,
  links, and existing visual blocks.
- Objective questions: all options, then a clearly labelled correct answer
  (including all correct selections for MSQ) and any option-specific
  explanations.
- Essay questions: clearly labelled model answer, marking scheme, and common
  mistakes, followed by the full explanation.
- A source/provenance note when the canonical question record supplies one.
  Do not call an answer “official” unless its source explicitly establishes
  that. Preserve duplicate-paper notes such as COA Final 2012's reuse of Final
  2011 questions.
- A consistent, quiet visual style with strong hierarchy, readable body text,
  sufficient whitespace, and restrained callouts for answers/explanations.
- Deliberate vertical breathing room: do not place questions directly one after
  another. Give every question block a clear bottom gap or divider, and give
  the prompt, model answer/correct answer, and explanation visibly separate
  sections with generous space between them. Keep each section label visually
  attached to its own content, not crowded against the preceding section.

Use a Markdown AST-based adapter (including GFM) to produce safe Typst content.
For code/math/complex tables, preserve legibility rather than flattening to
plain text. The converter must escape Typst-sensitive user content and must not
interpret raw HTML.

Provide Typst equivalents for all diagram types and named presets present in
the resolved OS/COA papers. At minimum this includes named OS/COA `visual`
presets and structured `gantt`, `memmap`, and `bits` fences. Diagram blocks
should stay close to their associated explanation. Unknown fences/presets must
be visible build errors; they must not disappear.

### App link and publication

Derive the companion URL from the common convention instead of adding
per-exam URL metadata:

```text
/content/<subjectId>/exam-companions/<examId>.pdf
```

Add a shared URL helper or equivalent typed derivation. The common setup
component should show a new button labelled **Questions & answers PDF** beside
**View original paper** when the original link exists; for a fixed mock, show
the companion action on its own. The accessible label/helper text should make
clear that the PDF contains model answers and full explanations. Use the
existing app styling and make the pair fit the sidebar responsively.

Historical exam routes pass the historical ID directly. Fixed mock routes use
the deterministic question selection already used to populate the quiz, so the
PDF and in-site mock must contain the same questions in the same order.

### Validation, tests, and instructions

- Extend `scripts/validation/validate-content.ts` to verify that every fixed
  indexed exam has its convention-named PDF, that its manifest fingerprint is
  current, and that any stored page-count/metadata checks are consistent.
- Extend content tests to cover OS and COA historical exams and fixed mocks,
  PDF URL derivation, mock question identity/order, and answer-field coverage.
- Add E2E coverage for the adjacent action and verify the static PDF responds
  successfully.
- Document the pipeline and conventions in content/architecture instructions:
  how to add an exam, regenerate PDFs, validate them, and sync/publish them for
  a future subject.
- Keep Typst installation/version requirements in the authoring workflow, not
  the deploy workflow. CI may validate committed artifacts without compiling
  Typst unless the repository already provisions it.

## Acceptance criteria

1. One generated PDF exists for every current OS and COA historical exam and
   every fixed seeded mock (27 total).
2. Historical question order and seeded mock question order exactly match the
   app's paper generation.
3. No question, answer, marking guidance, explanation, source note, or supported
   visual block is omitted from a generated PDF.
4. The PDFs are readable and navigable, with distinct question, answer, and
   explanation hierarchy and generous whitespace between questions and between
   each question, answer, and explanation section.
5. The shared setup page exposes the PDF action for historical papers and fixed
   mocks, with the original-paper action unchanged.
6. The static sync publishes each PDF, and validation catches missing/stale
   outputs.
7. The same documented workflow can produce PDFs for a newly added subject
   without subject-specific UI or pipeline branches.
8. Relevant content validation, web tests, lint/typecheck, static build, and E2E
   checks pass.

## Implementation calls left to the builder

- Choose the GFM parser/AST dependency and keep it explicit in the correct
  package manifest.
- Choose the least brittle way to share mock generation logic between the
  content pipeline and app.
- Decide exact page-break rules for long answers and tables, while ensuring
  diagrams and their surrounding explanations stay together where practical.
- Select readable colors and Typst primitives that work in color and grayscale.
