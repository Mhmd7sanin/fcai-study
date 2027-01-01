# Content Ingestion Pipeline

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Current subjects:** Computer Architecture and Organization (`coa`, CS331) and Operating Systems (`os`, CS341). The workflow below applies to future subject IDs too.
**Date:** 2027-01-01
**Status:** Implemented for CAO and OS; OS Final 2025 integrated and verified 2027-01-01

---

## 1. Source Inventory (`subjects/coa/`, 27 files)

Verified with `npm run inventory` → `data/manifests/inventory-coa.json` (24 PDF, 2 images,
1 text, 64 MB):

| Path | Type | Count | Role |
|---|---|---|---|
| `Book/Computer Organization and Design_ The Hardware_Software Interface.pdf` | Textbook (Patterson & Hennessy, 5th ed., 1024 pp) | 1 | **Primary knowledge source** |
| `Exam syllabus.txt` | Syllabus text | 1 | Scope authority |
| `lectures/Lecture 01…11 - *.pdf` | Lecture slides | 11 | Course emphasis: MIPS, datapath, pipeline, hazards, caches |
| `labs/Lab 1…5 - *.pdf` | Labs | 5 | C, arithmetic, MIPS syscalls/QtSpim, conditionals, loops |
| `exams/final/` | Finals 2009, 2011, 2012, 2013, 2014, 2016, 2017 | 7 files (2 JPG scans: 2011, 2017) | Professor final style |
| `exams/midterm/` | Midterm 2026 Part 1 (JPEG named `.pdf`), Part 2 | 2 | Professor midterm style |
| `Final Exams Schedule General Programs - Fall 2026-2027 - V1.pdf` | Schedule | 1 | Real exam date for both subjects (CAO 5 Jan 2027, OS 2 Jan 2027); a copy lives in each `subjects/<id>/` folder |

**Syllabus scope:** ch1 whole; ch2 up to 2.14 excluding 2.8 and 2.9; ch4 up to 4.10; ch5 up
to 5.5. **Organization:** lecture-based (11 lectures), chapters carry the textbook section
IDs used for coverage.

---

## 2. Workflow as Executed

| Step | Tool / artefact | Output |
|---|---|---|
| 1. Inventory | `npm run inventory` (`scripts/ingestion/inventory.ts`) | `data/manifests/inventory-coa.json` with type, size, MIME, PDF page count |
| 2. Read sources | Textbook TOC + lecture/lab PDFs + exam scans inspected page by page | Verified chapter/section list, lecture titles, exam structure |
| 3. Transcribe exams | Manual/agent transcription, visually verified | `data/extraction/coa/exam-transcriptions.md` (verbatim questions, marks, printed dates, `[sic]` and inference notes) |
| 4. Subject config | Author `data/subjects/coa.subject.json` | 4 chapters with sections + excluded sections, 11 lectures, 5 labs, real exam schedule |
| 5. Materials catalog | Author `data/materials/coa/index.json` | 28 material entries in 6 categories (textbook 1, lecture 11, lab 5, past-exam 9, schedule 1, syllabus 1), real `sourceFile` paths, real page counts |
| 6. Study guide coverage notes | Chapter-by-chapter coverage check | `data/extraction/coa/guides/ch{1,2,4,5}-*-coverage.md` |
| 7. Study guides | Typst sources in `scripts/study-guide-generation/typst/` | `data/study-guides/coa/pdfs/*.pdf` + `data/study-guides/coa/index.json` |
| 8. Exam index | Author `data/exams/<subject>/index.json` + `exam-structure.json` | CAO: 9 historical + 5 mocks + 1 essay template; OS: 8 historical + 5 mocks + 1 mixed template |
| 9. Question authoring | Parts written against the textbook/exams | `data/questions/coa/parts/*.json` (7 files: authored ch1/ch2/ch4/ch5 + historical a/b/c) |
| 10. Assemble | `npx tsx scripts/question-processing/assemble.ts` | Merges parts → `bank.json` (sorted, unique ids), runs validator with `--coverage` |
| 11. Validate | `npm run validate:questions`, `npm run validate:content`, `npm run coverage` | 0 errors, 0 warnings; `coverage-matrix.json` regenerated |
| 12. Sync to web | `npm run sync` (`web/scripts/sync-content.mjs`) | `web/src/content/*.json` + `index.ts`, `web/public/content/coa/...` |

### Source findings recorded during ingestion

- **`2012.pdf` is the same paper as `2011.jpg`** (header: Fall 2011, 10 January 2012). Both
  files are kept; exam `final-2012` has `duplicateOf: "final-2011"` and shares its question
  ids. The material entry is kept for the 2012 file.
- **`2011.jpg` and `2017.jpg`** are image scans; they remain `kind: "image"` in the viewer
  and were transcribed for the bank.
- **`Midterm 2026(part1).pdf` is a JPEG with a `.pdf` extension**; the catalog keeps
  `kind: "image"`.
- **2013 Question 5 prompt** was not legible in the scan; the transcription flags the
  inferred prompt explicitly. No date, mark or question was invented.
- All historical papers are **essay/written-answer only**, 2 hours for finals and 60 minutes
  for the midterms; printed marks per question are reproduced exactly.
- The printed `dateLabel` on each exam is the date printed on that paper (e.g. Final 2009
  sat on 16 Jan 2010), not a fabricated date.

---

## 3. Source Preservation Rules

### Mandatory propagation rule for every subject

This pipeline is not complete when a new source file is only inventoried or
catalogued. For `coa`, `os`, and every future subject, apply the
[subject-content update playbook](updating-subject-content.md) and check all
dependent layers together:

```text
raw source → inventory → material catalog → subject scope and mappings
           → questions/coverage and exam metadata → affected study guides
           → synced routes, tests, and counts in project documentation
```

The material type determines which downstream surfaces change. A lab does not
automatically change the final-exam blueprint; a new final usually does
require a transcription, historical question part, exam entry, chapter
practice tags, guide review, and a check of generation provenance. For every
surface, either update it or record why it is unaffected. This prevents a
new subject or source from becoming an isolated file with no connection to
the learning flow.

| Rule | How it is enforced |
|---|---|
| Raw originals are never modified | `subjects/<id>/` is read-only; sync copies files byte-for-byte |
| Raw ≠ processed ≠ published | `subjects/` (raw) → `data/` (authored/validated) → `web/src/content` + `web/public/content` (generated, gitignored) |
| Published files are regenerated | `web/scripts/sync-content.mjs` wipes and rebuilds its outputs on every run |
| Source references kept | Every question has `source`; validator rejects questions without a locator and pages beyond the file's page count |
| Deterministic pipeline | Inventory, validation, coverage and sync are deterministic (coverage `generatedAt` timestamps aside) |
| Originals stay separate from guides | Visual study guides are original PDFs under `study-guides/`, never replacements for `originals/` |

---

## 4. Scripts

| Script | Command | Purpose |
|---|---|---|
| `scripts/ingestion/inventory.ts` | `npm run inventory [subject]` | Walk `subjects/<id>/`, write `data/manifests/inventory-<id>.json` |
| `scripts/question-processing/assemble.ts` | `npx tsx scripts/question-processing/assemble.ts` | Merge `parts/*.json` → `bank.json`, then validate with coverage |
| `scripts/question-processing/validate.ts` | `npm run validate:questions [file] [--coverage]` | Schema + semantic + bank-level rules |
| `scripts/validation/validate-content.ts` | `npm run validate:content` | Cross-dataset validation (subjects, materials, exams, guides, coverage) |
| `scripts/pdf-generation/typst-pipeline.ts` | `npm run build:guides -- <guide-id>` | Compile a Typst guide into its owning subject's `data/study-guides/<subject>/pdfs/` |
| `web/scripts/sync-content.mjs` | `npm run sync` | Copy datasets/files into the web app + write typed registry |
| `web/scripts/copy-pdf-worker.mjs` | `npm run copy-pdf-worker` (from `web/`) | Copy `pdfium.wasm` to `public/` |

Extraction/transcription itself (reading scanned papers, authoring questions) is manual or
agent-assisted and recorded in `data/extraction/`; there is no automated OCR dependency in
the build.

---

## 5. Output Datasets

```text
data/
├── subjects/coa.subject.json             # available
├── subjects/os.subject.json              # available
├── materials/coa/index.json              # 28 materials
├── materials/os/index.json               # 28 materials
├── exams/coa/index.json                  # 9 historical entries + 5 mocks + 1 final template
├── exams/os/index.json                   # 8 historical + 5 mocks + 1 mixed template
├── exams/<subject>/exam-structure.json   # real paper/section/mark structure
├── study-guides/coa/index.json + pdfs/   # 4 guides
├── study-guides/os/index.json + pdfs/    # 7 guides
├── questions/coa/bank.json               # 126 questions, version 2
├── questions/os/bank.json                # 371 questions, version 3
├── questions/<subject>/coverage-matrix.json
├── questions/<subject>/parts/*.json
├── extraction/coa/exam-transcriptions.md
├── extraction/os/exam-transcriptions.md
└── extraction/<subject>/guides/*-coverage.md
└── manifests/inventory-<subject>.json
```

Everything under `data/` is tracked; everything the web app generates from it is not.
