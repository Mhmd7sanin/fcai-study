# Implementation Progress

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Last updated:** 2026-12-29
**Overall status:** Computer Architecture & Organization (`coa`) **implemented and verified**.
Operating Systems (`os`) is a **coming-soon placeholder** — no OS content is processed until
CAO is approved. Repository pushed to `https://github.com/Mhmd7sanin/fcai-study` (`main`).

---

## 1. Status by Area

### Content (CAO)
- [x] Real sources inventoried: 27 files under `subjects/coa/` (textbook 1024 pp, 11
      lectures, 5 labs, 7 final papers incl. 2 JPG scans, 2 midterm parts, syllabus, schedule).
- [x] `data/subjects/coa.subject.json` — 4 chapters with sections/exclusions, 11 lectures,
      5 labs, real exam schedule (Tue 5 Jan 2027, 09:00–11:00 Africa/Cairo, from the schedule
      PDF), question bank version 2.
- [x] `data/subjects/os.subject.json` — `coming-soon`, real schedule (Sat 2 Jan 2027) shown on
      the home card only. No OS materials/exams/guides/questions.
- [x] `data/materials/coa/index.json` — 28 materials in 6 categories (textbook 1, lectures
      11, labs 5, past exams 9, schedule 1, syllabus text 1), page counts verified.
- [x] `data/exams/coa/index.json` — 10 historical exams (2 midterms, 8 finals incl. the
      2012 duplicate of 2011), 3 predefined mocks (seeds 1001–1003), templates `final`
      (6 slots, 120 min) and `midterm` (4 slots, 60 min).
- [x] `data/questions/coa/` — 126 questions (50 mcq, 11 msq, 11 true_false, 54 essay;
      ch1 27 / ch2 38 / ch4 37 / ch5 24; textbook 85, historical_exam 37, reframed 4),
      authored in 7 part files, assembled to `bank.json` (v2), `coverage-matrix.json`
      generated (every non-exempt section covered, no gaps).
- [x] 4 Typst study guides (22 / 22 / 24 / 21 pages) in `data/study-guides/coa/` with
      per-chapter coverage notes and shared template.
- [x] Extraction notes: `data/extraction/coa/exam-transcriptions.md` (276 lines, verbatim),
      `data/extraction/coa/guides/*-coverage.md`.

### Tooling
- [x] `scripts/shared/schema.ts` (Zod 4), `scripts/ingestion/inventory.ts`,
      `scripts/question-processing/validate.ts`, `assemble.ts`,
      `scripts/validation/validate-content.ts`, `scripts/pdf-generation/typst-pipeline.ts`.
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
- [x] `npm run validate:questions` → 126 validated, 0 errors, 0 warnings.
- [x] `npm run validate:content` → 0 errors, 0 warnings.
- [x] `web`: ESLint 0 warnings, `tsc --noEmit` clean, **39 Vitest tests pass** (6 files),
      `next build` exports **73 HTML files** to `web/out/`, **4 Playwright E2E tests pass**
      against the static export.
- [x] `npm audit` (web): 0 vulnerabilities after upgrading Next.js to 16.5.3.
- [x] CI workflow: content validation job + web job (lint, typecheck, test, build, E2E,
      artifact upload). Both lockfiles verified with `npm ci`.

### Documentation
- [x] Full `docs/` set per prompt §19 (see `docs/architecture/folder-structure.md` §4),
      `README.md`, `NOTICE.md`, `summary.md` (Phase 0 plan, marked historical).

---

## 2. Numbers Snapshot

| Metric | Value |
|---|---|
| Questions | 126 (50 mcq / 11 msq / 11 true_false / 54 essay) |
| Historical exams | 10 (8 distinct papers + duplicate) |
| Predefined mocks / templates | 3 (seeds 1001–1003) / 2 |
| Study guides | 4 PDFs (89 pages total) |
| Original materials | 28 entries (27 source files) |
| Screens | 18 |
| Static export | 73 HTML files (~87 MB incl. PDFs and WASM) |
| Unit/integration tests | 39 |
| E2E tests | 4 |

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
8. **OS is intentionally absent:** only the coming-soon card and workspace notice exist.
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

Latest local run (2026-12-29): all of the above passed (39 unit tests, 4 E2E tests,
0 lint warnings, 0 audit findings).

---

## 5. Remaining Before Phase 6 (OS)

- [ ] Stakeholder review/sign-off of CAO content (question accuracy, guide quality,
      historical transcriptions).
- [ ] Optional: split the largest components; automated PDF-viewer smoke test; visual
      regression / axe checks.
- [ ] After approval: ingest `subjects/os/` using the same pipeline, author `data/**/os`
      datasets, flip `os.subject.json.status` to `available` — no page code changes needed.
