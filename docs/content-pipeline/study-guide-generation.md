# Visual Study Guides & PDF Generation

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Date:** 2026-12-29
**Status:** Implemented — 4 guides compiled with Typst 0.15.1

---

## 1. Purpose & Separation

Visual Study Guides are **original explanatory PDFs** authored for this project and typeset
with Typst. They explain each syllabus chapter in the clearest possible form (definitions,
worked examples, comparison tables, pipeline/memory diagrams) — they are not summaries and
they **never replace** the professor's materials.

Two independent collections in the Study section:

| Collection | Source | Location |
|---|---|---|
| **Original Materials** | Professor's untouched PDFs/scans/text | `subjects/coa/` → `/content/coa/originals/...` |
| **Visual Study Guides** | Typst sources in this repo | `scripts/study-guide-generation/typst/<subject>/*.typ` → `data/study-guides/<subject>/pdfs/` → `/content/<subject>/study-guides/...` |

---

## 2. Published Guides

| Guide id | Chapter | Sections | Pages | Source file |
|---|---|---|---|---|
| `ch1-computer-abstractions` | ch1 Computer Abstractions and Technology | 1.1–1.11 | 22 | `ch1-computer-abstractions.typ` |
| `ch2-instructions` | ch2 Instructions: Language of the Computer | 2.1–2.14 (excl. 2.8, 2.9) | 22 | `ch2-instructions.typ` |
| `ch4-processor` | ch4 The Processor | 4.1–4.10 | 24 | `ch4-processor.typ` |
| `ch5-memory-hierarchy` | ch5 Large and Fast: Exploiting Memory Hierarchy | 5.1–5.5 | 21 | `ch5-memory-hierarchy.typ` |

Metadata lives in `data/study-guides/coa/index.json` (`id`, `title`, `chapterId`,
`sectionRange`, `description`, `pdfUrl`, `pageCount`, `generatedAt`). Page counts in the
index are validated against the actual PDFs.

Coverage notes written during authoring (topic-by-topic mapping to source sections):
`data/extraction/coa/guides/ch{1,2,4,5}-*-coverage.md`.

---

## 3. Procedure (per chapter)

1. **Establish the exact range** from `Exam syllabus.txt` and the chapter's section list in
   `data/subjects/coa.subject.json`. Excluded sections (2.8, 2.9) are not covered; ch1
   §1.12–1.13 are historical notes/exercises and not part of the guide.
2. **Build a coverage map** (`data/extraction/coa/guides/<guide>-coverage.md`): headings,
   definitions, processes, comparisons, equations, examples, diagrams.
3. **Explain each topic** in the format that fits: plain explanation, worked example,
   comparison table, step-by-step trace, diagram, or derivation. Textbook is the reference;
   no syllabus expansion (supplementary notes are marked as such).
4. **Draw original visuals natively in Typst** using the template's helpers (`diagram`,
   `data-table`, `field-row`, `stage`, `arrow`) — vectors only, no decorative images.
5. **Typeset the PDF** with the shared template `scripts/study-guide-generation/typst/lib/guide.typ`
   (OS guides use the thin `lib/os.typ` wrapper with the OS palette/helpers). Sources live in
   `typst/<subject>/` and import `../lib/...`; the pipeline compiles with `typst compile --root typst/`.
6. **Validate** topic coverage and compile cleanly; record final page count in the index.
7. **Publish**: PDFs stay in `data/study-guides/<subject>/pdfs/`; `npm run sync` copies them to
   `web/public/content/<subject>/study-guides/` and the index to `web/src/content/<subject>/guides.json`.

---

## 4. Typst Pipeline

- **Engine:** Typst 0.15.1, single binary, deterministic output. Chosen over HTML→PDF
  (Playwright) for precise academic typesetting, native SVG/math, and no browser bundle
  (ADR-05).
- **Template (`lib/guide.typ`):** A4, 19 mm margins, Libertinus Serif body / DejaVu Sans
  labels / New Computer Modern Math, paper/ink palette matching the app (ink `#1c1b18`,
  navy `#1f3a5f`, rust `#a24a1f`, green `#2f5d50`), cover header (chapter label, title,
  range, description, lectures, "what the exam cares about"), table of contents, running
  footer with chapter label + page number, and reusable blocks:
  `definition`, `keypoint`, `example`, `exam-note`, `pitfall`, `source-note` (citations),
  `diagram` (captioned figure, 100% width), `data-table`, `field-row`, `stage`/`arrow`
  (pipeline/datapath diagrams), `code-block`.
- **Build command:**

```bash
npm run build:guides -- ch1-computer-abstractions
# → data/study-guides/coa/pdfs/ch1-computer-abstractions.pdf
npm run build:guides -- os-ch1-introduction
# → data/study-guides/os/pdfs/os-ch1-introduction.pdf
npm run sync   # copy into web/public/content + registry
```

`scripts/pdf-generation/typst-pipeline.ts` resolves the guide's subject from
`data/study-guides/*/index.json` (falling back to the `os-` id prefix), lists available
guides when no id is given and fails loudly if Typst or the source file is missing.

- **Web viewer:** the same `PdfViewer` (EmbedPDF + self-hosted `pdfium.wasm`) renders guide
  PDFs; the guide page also links the chapter's practice questions and the original
  materials.

---

## 5. Quality Gates (per guide)

- [x] Every non-excluded syllabus section in range has an explanation
- [x] Definitions, comparisons, worked examples and diagrams checked against the textbook
- [x] Source notes present (section/page references) — no fabricated references
- [x] No content beyond syllabus scope (supplementary notes marked)
- [x] TOC matches headings; footer page numbers; compiles without Typst warnings that break layout
- [x] `pageCount` in the index equals the PDF's real page count (checked by `validate:content`)
- [x] Opens in the EmbedPDF viewer; PDF served same-origin from `/content/coa/study-guides/`

---

## 6. Agent / Tooling Notes

Guide authoring used research and writing sessions constrained to the textbook and course
files; coverage notes were written per chapter before typesetting. Visuals are original
Typst vector code authored in-repo (no external images, no AI-generated raster art). The
guide PDFs and their Typst sources are published in the repository so anyone can rebuild
or extend them with the commands above.
