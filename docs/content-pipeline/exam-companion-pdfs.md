# Exam Companion PDFs

Exam companion PDFs are generated study copies of indexed exams. They bring the
paper, answers, and explanations together; they do not replace or alter an
original professor paper. The same pipeline serves OS, COA, and future subjects.

## Scope and sources of truth

For every **available subject**, generate one PDF for every historical exam and
every fixed seeded mock in `data/exams/<subject>/index.json`. Keep one artifact
per indexed exam ID, including records that intentionally reuse another paper's
question records. A mock's fixed template and seed resolve its questions through
the same deterministic selection logic used by the app.

Arbitrary mocks created in the browser are excluded: they are user-local
IndexedDB records, not fixed entries in a subject exam index.

The exam index, canonical question bank, and shared mock-generation logic are
the content sources. For historical exams, preserve `questionIds` order exactly.
For fixed mocks, preserve the resolved question order. Do not hand-author a
second copy of exam content or add per-exam PDF URLs.

## Artifact and public URL convention

The generated, tracked PDF for exam `<exam-id>` is:

```text
data/exam-companions/<subject>/pdfs/<exam-id>.pdf
```

Its published same-origin URL is:

```text
/content/<subject>/exam-companions/<exam-id>.pdf
```

The PDF is a generated artifact of the exam index and canonical bank. The
generator also maintains a manifest with per-exam source fingerprints (including
the resolved content and relevant bank/generator versions). Treat that manifest
as generated output: do not edit it by hand.

## Build, validate, and publish

Run the build from the repository root whenever an indexed exam, its source
questions/answers, bank version, or mock-selection logic changes:

```bash
npm run build:exam-companions
npm run validate:questions
npm run validate:content
npm run sync
```

The build scans all available subjects and all eligible indexed exam records;
it is not a per-subject manual export. `validate:content` checks that expected
PDFs and manifest entries exist, manifest references are valid, and source
fingerprints are current.
If a PDF is missing or stale, rebuild it and rerun validation rather than
editing the PDF or manifest manually. `npm run sync` publishes the artifacts to
`web/public/content/`; do not edit synced output.

Review representative short and long PDFs after a build: confirm question order,
answers and explanations, provenance notes, supported visual blocks, and
readable page breaks and whitespace. Normal web validation/build and deployment
consume the generated PDFs; they do **not** compile Typst. Typst is required only
when regenerating companion PDFs.

## Content and provenance requirements

Render the full question prompt and context, options, correct answer(s) or essay
model answer, option-specific explanations, marking guidance, common mistakes,
full explanation, and any available source note. Preserve the content structure
used by the bank, including headings, lists, emphasis, links, code, tables, and
math. Do not silently omit unsupported content.

Answers may come from different sources. Preserve the canonical answer
provenance when supplied, and call an answer **official** only when its source
explicitly establishes that. A generated or authored model answer is not
automatically an official answer key.

Support all named `visual` presets and structured `gantt`, `memmap`, and `bits`
fences used by the indexed OS and COA papers. When future content introduces a
new preset or structured visual, add renderer support before relying on it in a
companion. Unknown diagram IDs or unsupported constructs must fail the build
with a useful error rather than disappearing from an apparently complete PDF.

## Layout quality

Use a clear question/answer/explanation hierarchy with readable body text,
bookmarks and page numbers. Each question needs visible separation from the next.
Within each question, leave generous, clearly visible space between the prompt,
answer or marking guidance, and explanation; keep each section label visually
attached to its own content. Keep headings with their content and avoid awkward
page breaks where practical. A technically successful compile is not enough if the
result is crowded or difficult to scan.

## Onboarding another subject

When a subject is made available with a valid exam index and canonical bank, the
shared command includes it automatically. Add no subject-specific PDF template,
URL field, or UI branch. Build and validate the PDFs, then sync them using the
commands above. The same indexed historical/fixed-seed rule applies; arbitrary
browser-created mocks remain outside the static artifact set.
