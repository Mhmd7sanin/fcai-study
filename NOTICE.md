# Third-Party Content Notice

Educational materials in this repository are **not** licensed under the MIT License that
applies to the application source code.

## What is MIT-licensed

- The Next.js web application (`web/src/`, `web/e2e/`, `web/scripts/`)
- Ingestion, validation, question-processing and PDF-generation tooling (`scripts/`)
- JSON schemas, build configuration and CI workflows
- Documentation (`docs/`, `README.md`)

Copyright (c) 2026. See [LICENSE](LICENSE).

## What is not MIT-licensed

### Course materials (`subjects/`)

Raw source materials under `subjects/coa/` and `subjects/os/` (textbook PDF, lecture slides,
labs, past exam papers, exam schedule, syllabus) are course materials provided by the
instructor and institution. They remain the property of their authors and institution. They
are included for personal academic study only. Do not redistribute them as official course
or exam material.

Scanned or photographed past papers (for example `subjects/coa/exams/final/2011.jpg` and
`2017.jpg`) are verbatim reproductions of the originals and carry the same restriction.

### Derived study content (`data/`)

The question bank (`data/questions/`), exam definitions (`data/exams/`) and visual study
guides (`data/study-guides/`) were authored from the course materials above for personal
study. They are published in this repository for use with the application, not as official
course material, and should not be redistributed commercially.

Note: `data/study-guides/` PDFs are original explanatory documents typeset by this project;
they are kept separate from—and never replace—the professor's original materials.

### Generated copies

`web/src/content/` and `web/public/content/` are build-time copies produced by
`web/scripts/sync-content.mjs`. They are gitignored and inherit the status of the sources
they copy.

## Disclaimer

This project is **not affiliated** with Cairo University, the Faculty of Computers &
Artificial Intelligence, the course staff, or any publisher. Materials are provided as-is
for students preparing for their courses. Exam dates and printed marks are transcribed from
the uploaded schedule and papers; no dates, questions or page references were invented
(see `docs/content-pipeline/question-generation.md` for the few explicitly flagged
transcription notes).
