# Implementation Progress

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Last updated:** 2027-01-02
**Overall status:** Computer Architecture & Organization (`coa`) and Operating Systems (`os`)
are implemented and verified. OS Final 2025 is integrated across its bank, exam/material
catalogs, chapter practice, and seven rebuilt guides. The Main Memory and Virtual Memory
guides have been redesigned with step-by-step explanations, diagrams, and worked examples.

---

## 1. Status by Area

### Content (CAO)
- [x] Real sources inventoried: 27 files under `subjects/coa/` (textbook 1024 pp, 11
      lectures, 5 labs, 7 final papers incl. 2 JPG scans, 2 midterm parts, syllabus, schedule).
- [x] `data/subjects/coa.subject.json` — 4 chapters with sections/exclusions, 11 lectures,
      5 labs, real exam schedule (Tue 5 Jan 2027, 09:00–11:00 Africa/Cairo, from the schedule
      PDF), question bank version 2.
- [x] `data/subjects/os.subject.json` — `available`, 7 chapters, 7 lectures, 6 labs, real
      schedule (Sat 2 Jan 2027, 09:00–11:00, from the schedule PDF), question bank version 3.
- [x] `data/materials/coa/index.json` — 28 materials in 6 categories (textbook 1, lectures
      11, labs 5, past exams 9, schedule 1, syllabus text 1), page counts verified.
- [x] `data/exams/coa/index.json` — 9 historical entries (2 midterm parts + 7 finals, with
      final-2012 a duplicate of final-2011), 5 predefined mocks (seeds 1001–1005), one
      `final` template (6 essay theme slots, 120 min); `exam-structure.json` records the
      all-essay paper format.
- [x] `data/questions/coa/` — 126 questions (50 mcq, 11 msq, 11 true_false, 54 essay;
      ch1 27 / ch2 38 / ch4 37 / ch5 24; textbook 85, historical_exam 37, reframed 4),
      authored in 7 part files, assembled to `bank.json` (v2), `coverage-matrix.json`
      generated (every non-exempt section covered, no gaps).
- [x] 4 Typst study guides (22 / 22 / 24 / 21 pages) in `data/study-guides/coa/` with
      per-chapter coverage notes and shared template.
- [x] Extraction notes: `data/extraction/coa/exam-transcriptions.md` (276 lines, verbatim),
      `data/extraction/coa/guides/*-coverage.md`.

### Content (OS)
- [x] Real sources inventoried: 28 files under `subjects/os/` (textbook 944 pp, 7 lectures,
      6 labs, 5 midterms + 3 answer keys, 3 finals, schedule, syllabus).
- [x] `data/materials/os/index.json` — 28 materials in 6 categories (textbook 1, lectures 7,
      labs 6, past exams 12, schedule 1, syllabus text 1), page counts verified.
- [x] `data/exams/os/index.json` — 8 historical exams (5 midterms, 3 finals), 5 predefined
      mocks (seeds 2001–2005), template `final` (20 T/F + 20 MCQ/complete + 6 written slots,
      120 min). Final 2025 is included; its paper does not print a duration, so the record
      uses 120 minutes to match the other OS finals.
- [x] `data/questions/os/` — 371 questions (181 mcq, 103 true_false, 76 essay, 11 msq;
      ch1 47 / ch2 36 / ch3 72 / ch5 47 / ch6 51 / ch8 58 / ch9 60; historical_exam 255,
      textbook 52, lecture 41, lab 13, reframed 10), authored in 11 part files, assembled
      to `bank.json` (v3), `coverage-matrix.json` generated (every non-exempt section
      covered, no gaps).
- [x] 2027-01-01 full answer/explanation audit of the original 326 OS questions against
      Wassif's lecture slides, labs, the seven earlier past papers and Silberschatz/Galvin/Gagne 9e.
      Every scheduling/page-replacement/allocation trace was re-simulated; key corrections
      include the Final-2023 RR average (9.75 under the Lab 4 arrival-first tie rule; the
      printed 10.25 is absent from the options), Final-2023 Q69 (12 evictions vs 15 faults),
      the Midterm-2022 readers–writers blocking trace, the Midterm-2026 boot-sequence T/F,
      and the Final-2024 RR tie-rule note. Printed questions with no exact valid option were
      adapted for exact scoring, with the original wording/key recorded in `source.note`.
      Essay diagrams were moved into `modelAnswer` (the surface the app renders), and the
      shared OS diagram presets were corrected (TLB-miss vs page-fault, clock trace,
      fragmentation labels, process-state preemption wording).
- [x] Final 2025's 45 items were independently solved and checked. The TLB EAT (130 ns),
      page-fault totals (LRU 12, FIFO 15), and all six scheduling averages were cross-checked;
      printed numbering and wording ambiguities are documented rather than silently normalized.
- [x] 7 Typst study guides (20 / 22 / 22 / 23 / 23 / 35 / 21 pages = 166 pages) in
      `data/study-guides/os/` with per-chapter coverage notes and shared `lib/os.typ`; Final
      2025 topic maps and worked TLB/page-replacement material have been added across all
      seven source guides.
- [x] Extraction notes: `data/extraction/os/exam-transcriptions.md` (updated verbatim
      transcription plus the separate historical note about the older duplicate scan),
      `data/extraction/os/guides/*-coverage.md`.

### Tooling
- [x] `scripts/shared/schema.ts` (Zod 4), `scripts/ingestion/inventory.ts`,
      `scripts/question-processing/validate.ts`, `assemble.ts`,
      `scripts/validation/validate-content.ts`, `scripts/pdf-generation/typst-pipeline.ts`.
- [x] `web/scripts/ensure-static-rsc-flat.mjs` (runs as the web `postbuild` step):
      copies nested dynamic-route RSC `__PAGE__.txt` payloads to the flat segment
      filenames the Next 16 client router requests, fixing client-side navigation to
      `[param]` routes in static exports where the exporter emits nested payload
      directories (idempotent no-op when flat files already exist).
- [x] Root `package.json` scripts all point to existing files and pass:
      `validate:questions`, `validate:content`, `coverage`, `inventory`, `build:guides`, `sync`.

### Web application (`web/`)
- [x] Next.js 16.5.3 static export (`output: "export"`, `trailingSlash: true`),
      React 19.2.4, TypeScript 5, Tailwind 4; sync-based content pipeline; special
      `serve:out` script.
- [x] All 18 screens implemented; routes: home; subject workspace; materials index/viewer;
      guides index/viewer; past papers (midterms/finals); mocks (ready/builder/generated);
      exam setup; practice hub & scope; saved; `/take`; `/results`.
- [x] Engine: practice & simulation modes, all 4 question types, check/reveal/self-assessment,
      autosave (300 ms) + flush on hide, absolute-deadline timer, pause/resume, per-question
      timing, question palette + flags, auto-submit on expiry, submit/exit dialogs.
- [x] Results & review: immutable snapshots, score summary, pending-essay banner, timing
      stats, status filters, sort, essay self-assessment updates, saved toggle, retake links,
      per-question anchors.
- [x] Saved questions, single-question practice, seeded mock builder (template/scope/seed,
      deterministic preview), generated papers list, predefined mocks.
- [x] Backup & restore (export JSON, merge/replace import validated with Zod, erase-all).
- [x] Cairo-timezone exam countdown with upcoming/in-progress/finished/no-date states.
- [x] Responsive sidebar → drawer below 1024px; skip link; aria labels/roles; reduced motion.
- [x] PDF viewer: EmbedPDF + self-hosted `pdfium.wasm`; text material for syllabus.

### Quality
- [x] Explanation diagrams: shared Markdown renderer supports ```visual presets
      (10 OS + 7 COA themed vector/HTML diagrams), ```gantt schedules,
      ```memmap bars and ```bits field layouts (`web/src/components/ui/diagram/`).
      47 OS + 21 COA diagram blocks across explanations and model answers (28 visual,
      16 Gantt, 3 bit-layout for OS); covered by `markdown-diagrams.test.tsx` and
      visually QA'd in the browser.
- [x] `npm run validate:questions` → 126 (coa) + 371 (os) validated, 0 errors, 0 warnings.
- [x] `npm run validate:content` → 0 errors, 0 warnings (both subjects available).
- [x] `web`: ESLint 0 warnings, `tsc --noEmit` clean, **132 Vitest tests pass** (22 files),
      `next build` exports 148 static pages to `web/out/`, and **13 Playwright E2E tests pass**
      against the static export.
- [x] One intervening Vitest run had two 5-second timeouts; the subsequent identical run
      passed all 132 tests. Keep an eye on those timing-sensitive tests in future runs.
- [x] `npm audit` (web): 0 vulnerabilities after upgrading Next.js to 16.5.3.
- [x] CI workflow: content validation job + web job (lint, typecheck, test, build, E2E,
      artifact upload). Both lockfiles verified with `npm ci`.

### Documentation
- [x] Full `docs/` set per prompt §19 (see `docs/architecture/folder-structure.md` §4),
      `README.md`, `NOTICE.md`, `summary.md` (Phase 0 plan, marked historical).
- [x] Added a universal no-orphan-material impact sweep to the update playbook,
      ingestion workflow, new-subject checklist, and README. It applies to all
      current and future subjects and requires every dependent surface to be
      updated or explicitly marked unaffected.

---

## 2. Numbers Snapshot

| Metric | CAO | OS |
|---|---|---|
| Questions | 126 (50 mcq / 11 msq / 11 true_false / 54 essay) | 371 (181 mcq / 11 msq / 103 true_false / 76 essay) |
| Historical exams | 9 entries (2 midterm parts + 7 finals; 2012 duplicates 2011) | 8 (5 midterms, 3 finals) |
| Predefined mocks / templates | 5 (seeds 1001–1005) / 1 (`final`, 6 essay slots) | 5 (seeds 2001–2005) / 1 (`final`, 20 T/F + 20 MCQ + 6 essays) |
| Study guides | 4 PDFs (89 pages total) | 7 PDFs (166 pages total) |
| Original materials | 28 entries (27 source files) | 28 entries (28 source files) |
| Screens | 18 (shared by both subjects) | — |
| Unit/integration tests | 132 (22 files) | — |
| E2E tests | 13 | — |

---

## 3. Decisions, Notes & Known Deviations

1. **Note-midterm-p1 is a JPEG named `.pdf`**; catalogued as `kind: "image"`. `2011.jpg` and
   `2017.jpg` finals are scans kept as images and transcribed for the bank.
2. **2012 final = 2011 final** (same header/date). `final-2012` is `duplicateOf: "final-2011"`
   and shares question ids; the 2012 file is still viewable as an original.
3. **2013 Q5 prompt** was not legible in the scan; the inferred prompt is flagged in
   `exam-transcriptions.md` and `sourceNote`.
4. **Guide chapter ranges:** ch1 guide covers §1.1–1.11 (1.12–1.13 are historical/exercises
   excluded from the coverage requirement); ch2 excludes 2.8/2.9 per syllabus.
5. **UI kit is project-owned** (ADR-08): shadcn/ui, Base UI, Motion, Recharts, date-fns and
   `pdfjs-dist` were removed; no localStorage is used.
6. **File-size guideline:** 11 files exceed 150 lines (largest: `take-session.tsx` 578,
   `results-view.tsx` 416, `question-review.tsx` 311) — ADR-12.
7. **Automated test gaps:** PDF viewer canvas rendering is verified manually (E2E asserts
   viewer routes/links, not canvas); timer expiry is unit-tested rather than E2E; mobile
   drawer is checked manually.
8. **OS content (Phase 6):** 7 chapters, 7 study guides and a 326-question bank. §1.10 is
   coverage-exempt; §2.8/2.9 and §6.4/6.6/6.7 are outside the syllabus. Final 2025 is not
   published (the paper is Final 2023 with annotations) and is not cited as a source.
9. **`subjects/` replaced `content/`** as the raw-materials folder to match subject IDs and
   avoid confusion with `web/src/content` (generated).
10. **Local agent folders** (`.agent/`, `.opencode/`) are gitignored and optional; the repo
    builds without them.

---

## 4. Verification Commands (run before release)

```bash
# from repo root
npm ci
npm run validate:questions
npm run validate:content

# from web/
npm ci
npm run lint
npm run typecheck
npm test
npm run test:e2e      # builds the static export, then runs Playwright
```

Latest local run (2026-12-31): all of the above passed (50 unit/component tests, 4 E2E tests,
0 lint warnings, 0 audit findings).

---

## 5. Remaining After Phase 6 (OS)

- [ ] Stakeholder review/sign-off of CAO and OS content (question accuracy, guide quality,
      historical transcriptions).
- [ ] Optional: split the largest components; automated PDF-viewer smoke test; visual
      regression / axe checks.

Phase 6 (OS) is complete: `subjects/os/` ingested, `data/**/os` datasets authored, 7 study
guides compiled, `os.subject.json.status` flipped to `available` — no page code changes
were needed.
