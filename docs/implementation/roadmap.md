# Implementation Roadmap (As Built)

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Pattern:** Vertical slices — each slice delivers one complete, user-visible capability
**Date:** 2026-12-31
**Status:** Phases 0–5 **complete** for Computer Architecture & Organization (`coa`); Phase 6
(Operating Systems, `os`) **complete** — both subjects available.

The plan originally listed Sprints 1–19. This document records what was actually built and
in what order, with the concrete artefacts of each slice. Where the original plan changed
(for example, feature flags, an API layer, or Motion animations), the change is noted.

---

## Phase 0 — Discovery & Research (complete)

- [x] Reference repository analysis — `docs/research/reference-repository-analysis.md`
- [x] Technology evaluation (final stack) — `docs/research/technology-evaluation.md`
- [x] Design research — `docs/research/design-research.md`
- [x] Architecture, data model, folder structure, persistence, content schema — `docs/architecture/`
- [x] 18-screen specifications + navigation + design system — `docs/design/`
- [x] Content pipeline, validation rules, study-guide pipeline — `docs/content-pipeline/`
- [x] ADR log — `docs/decisions/architecture-decisions.md`
- [x] Risk register — `docs/implementation/risk-register.md`

---

## Delivery Slices (all completed)

### Slice 1 — Static app foundation + home subject selection

- Next.js 16.5.3 static export (`output: "export"`, `trailingSlash: true`,
  `turbopack.root`, `images.unoptimized`), React 19.2.4, Tailwind 4, custom UI kit.
- `data/subjects/{coa,os}.subject.json`; home grid with CAO available and OS coming-soon
  at launch (non-interactive card; OS became available in Phase 6).
- Evidence: `/` route, `features/home/subject-card.tsx`, E2E spec 1.

### Slice 2 — Subject workspace + sidebar/drawer + Cairo countdown

- `SubjectShell` (persistent 292px sidebar ≥1024px, drawer below), `PageHeader`, exam
  countdown panel with upcoming / in progress / finished / no-date states in `Africa/Cairo`.
- Sidebar navigation groups Study / Exams / Practice from `data/exams/coa/index.json`.
- Evidence: `/subjects/coa/`, `features/shell/*`, `features/workspace/*`.

### Slice 3 — Content ingestion, validation, inventory

- `scripts/ingestion/inventory.ts` → `data/manifests/inventory-coa.json` (27 files).
- `scripts/shared/schema.ts` (Zod), `scripts/question-processing/validate.ts`,
  `scripts/validation/validate-content.ts`, `scripts/question-processing/assemble.ts`.
- Root scripts: `inventory`, `validate:questions`, `validate:content`, `coverage`, `sync`,
  `test`.

### Slice 4 — Original Materials + EmbedPDF viewer

- `data/materials/coa/index.json` — 28 entries in 6 categories with real page counts.
- `features/viewer/pdf-viewer.tsx` (EmbedPDF, self-hosted `pdfium.wasm`), materials index
  and material viewer routes (PDF, JPG scans, syllabus text).

### Slice 5 — Visual Study Guides (Typst)

- Shared template `scripts/study-guide-generation/typst/lib/guide.typ`.
- 4 guides compiled to `data/study-guides/coa/pdfs/`: ch1 (22 pp), ch2 (22 pp), ch4
  (24 pp), ch5 (21 pp); coverage notes in `data/extraction/coa/guides/`.
- Guide index/viewer routes using the same PDF viewer.

### Slice 6 — Historical papers & exam setup

- `data/extraction/coa/exam-transcriptions.md` (verbatim transcripts), `data/exams/coa/index.json`
  (historical papers with duplicate handling and mock templates; the index now holds 9
  historical entries + 5 predefined mocks after later expansion).
- Past papers page (Midterms / Finals), exam setup page with simulation vs practice choice,
  attempt-in-progress resume, blueprint and attempt history.

### Slice 7 — Question bank (version 2, 126 questions)

- 7 parts under `data/questions/coa/parts/` → `bank.json` (50 mcq / 11 msq / 11 true_false /
  54 essay) + `coverage-matrix.json`.
- Validator: schema, semantics, bank rules, coverage; 0 errors / 0 warnings.

### Slice 8 — Attempt engine (practice + simulation)

- `lib/session.ts`, `lib/session-clock.ts`, `lib/session-result.ts`, `lib/grade.ts`.
- `/take/?session=` — one-question workspace: MCQ/MSQ/T-F check (practice) or direct save
  (simulation), essay reveal + self-assessment, autosave with flush, absolute-deadline
  countdown, pause/resume, per-question timing, palette + flags, submit/leave dialogs,
  auto-submit on expiry.
- Dexie schema v1 + v2 migration (`flagged`).

### Slice 9 — Results, review & saved questions

- Immutable `ResultRecord` snapshots; results summary, timing stats, filters, sort, essay
  self-assessment updates, question anchors, retake links.
- Saved questions page and one-question practice; bookmark toggles in review/practice.

### Slice 10 — Chapter/lecture practice selection

- Practice hub + scope pages (`/practice/chapter/ch1/`, `/practice/lecture/lec-01/`),
  start-all and per-question practice.

### Slice 11 — Seeded mock generation

- `lib/seed.ts` (FNV-1a + mulberry32), `lib/mocks.ts` (tiered eligibility, deterministic
  paper per seed+template+scope).
- Mocks page: ready mocks, builder (template, scope, seed, preview, start), generated
  papers list (Dexie `generatedExams`).

### Slice 12 — Backup, restore, erase

- `lib/backup.ts` (Zod-validated `qb-student-backup` v1), backup dialog (export, merge/
  replace import, two-step erase), available from home and sidebar footer.

### Slice 13 — Hardening, tests, CI, docs

- 39 Vitest tests at hardening (grade, session, mocks, db, content, question card); the suite
  now has 50 after Phase 6 (OS content + markdown-diagram tests).
- Playwright E2E (4 specs) against the static export via `web/scripts/serve-out.mjs`.
- CI: content job + web job (lint, typecheck, unit tests, build, Playwright, artifact).
- Next.js security bump to 16.5.3; `npm audit` 0 vulnerabilities; `npm ci` verified for both
  lockfiles.
- Documentation set rewritten to match the implementation; `.agent/` and `.opencode/`
  populated locally (gitignored).

---

## What Changed From the Original 19-Sprint Plan

| Original plan | As built | Why |
|---|---|---|
| `api/`, `domain/`, `persistence/`, `validation/` folders per feature | `features/<name>/` for UI + `lib/` for shared pure logic | No server → no controllers; shared logic is small and unit-tested (ADR-01) |
| Feature flags on every slice | None | Single-release educational repo; slices were validated with tests before commit |
| "Deploy to staging / demo" per sprint | Local verification + CI workflow; push at the end | Project delivered as a repository, not a hosted service |
| Every file < 150 lines | Guideline kept; 11 documented exceptions | Cohesive components would fragment badly (ADR-12) |
| Motion animations | CSS transitions only | ADR-08 |
| 19 sprints | 13 delivery slices | Work grouped by capability; same order and end state |

---

## Phase 6 — Operating Systems (`os`) — Complete (2026-12-31; Final 2025 update 2027-01-01)

Delivered with the same pipeline and schemas as CAO:

- [x] Ingested `subjects/os/` (textbook 944 pp, 7 lectures, 6 labs, 5 midterms, 3 finals,
      schedule, syllabus) → `data/materials/os/index.json` (28 entries).
- [x] Authored `data/exams/os/index.json` — 8 historical exams (5 midterms + Final 2023,
      2024 and 2025) + template `final` (20 T/F + 20 MCQ/complete + 6 written slots, 120 min) +
      5 seeded mocks (2001–2005).
- [x] Authored `data/questions/os/` — 371 questions in 11 part files (181 mcq, 103 true_false,
      76 essay, 11 msq), assembled to `bank.json` v3 with `coverage-matrix.json`
      (every non-exempt section covered).
- [x] Compiled 7 Typst study guides (154 pages) in `data/study-guides/os/` using the shared
      template + `lib/os.typ` helpers, with per-chapter coverage notes.
- [x] Flipped `data/subjects/os.subject.json` `status` to `"available"` — no page code
      changes were needed.
- [x] Updated web content tests for Final 2025 (371 OS questions, 8 historical papers,
      28 materials, all 45 exam IDs mapped across all 7 chapters). Full verification passes:
      content validators, lint, typecheck, 132 Vitest tests, 148-page static build, and
      13 Playwright E2E tests. One earlier unit-test run hit two transient timeouts; its
      identical rerun passed.

---

## Definition of Done (applied per slice)

- [x] Content validated by Zod + semantic rules (`validate:questions`, `validate:content`)
- [x] Unit/integration tests for logic (Vitest) and E2E for the main flows (Playwright)
- [x] Lint (`--max-warnings 0`), `tsc --noEmit` and static build pass
- [x] Docs updated to match the shipped behaviour
- [ ] Stakeholder sign-off of CAO and OS content (pending)
