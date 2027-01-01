# Architecture & Dev Plan — Professor-Based Exam Preparation & Study Platform

**Prepared by:** arch-dev-planner  
**Date:** 2026-12-27  
**Phase:** Phase 0 — Discovery & Research (Complete)  
**Status:** Historical — superseded by the implementation documents (see note below)

> **Note (2026-12-29):** This file preserves the original Phase 0 plan as written before
> implementation. Several details changed while building: the stack is now a project-owned
> UI kit (no shadcn/ui, Motion, Recharts or date-fns), persistence is Dexie only (no
> localStorage), raw materials live in `subjects/coa/` (subject code `coa`, not
> `computer-architecture`), the CAO exam date is 5 Jan 2027 09:00–11:00 Cairo time, and the
> roadmap was executed as 13 vertical slices. **Update (2026-12-31):** the second subject,
> Operating Systems (`os`, CS341), was completed on the same pipeline — 371 questions,
> 7 visual guides, 8 historical papers and mixed-format mocks — plus a native markdown
> diagram system (`visual`/`gantt`/`memmap`/`bits` fences). For the as-built state see
> [`docs/implementation/progress.md`](docs/implementation/progress.md),
> [`docs/decisions/architecture-decisions.md`](docs/decisions/architecture-decisions.md) and
> [`docs/research/technology-evaluation.md`](docs/research/technology-evaluation.md).

---

## 1. Executive Summary

We are building a browser-based, static, content-driven study platform for university students. It helps students prepare for professor-specific examinations through (1) professional visual study guides and (2) realistic exam practice following professors' patterns.

**Pattern:** MVVM (rich client) + content-driven modular monolith.  
**Stack:** Next.js 16 + React 19 + TypeScript + Tailwind 4 + shadcn/ui.  
**Persistence:** Dexie/IndexedDB (primary) + localStorage (preferences only).  
**PDF viewer:** EmbedPDF. **PDF generation:** Typst.  
**Deployment:** Static export, no backend, no accounts, no analytics.  
**First subject:** Computer Architecture and Organization. OS reserved for later.

**12 sprints to first subject completion**, then OS as subject #2 via config only.

---

## 2. What I Studied (Reference Repository)

I cloned and fully inspected `zzokm/web-study` (https://github.com/zzokm/web-study), including:

- All source under `web/src/` (App Router, components, lib, hooks, types)
- All data under `data/` (exams, lectures, manifests, explanations)
- `docs/FEATURES.md`, `README.md`, `NOTICE.md`, `web/README.md`
- Package dependencies, Next.js config, Tailwind/shadcn setup
- PDF viewer (EmbedPDF + pdf.js worker/wasm), exam engine, timing, persistence, results, countdown, mock generation

**Key takeaways adopted:** static content-driven architecture, one-question-at-a-time exam engine, Cairo-timezone countdown, EmbedPDF viewer, seeded mock generation, persisted sessions, `?page=N` PDF deep-links.

**Key gaps we're addressing:** single-subject only (we add subject selection), localStorage-only persistence (we upgrade to Dexie), no study guides (we add them), stats-heavy home (we make it a clean subject grid), analytics/tracking (we remove it entirely).

---

## 3. Uploaded Computer Architecture Source (Verified)

From `subjects/Computer arch/`:
- Textbook: *Computer Organization and Design* (1 PDF, ~23MB)
- Syllabus: ch1 whole; ch2 to 2.14 (no 2.8, 2.9); ch4 to 4.10; ch5 to 5.5
- 11 lectures (MIPS, processor, pipeline, hazards)
- 5 labs (C programming, MIPS, QtSpim, loops)
- 7 finals (2009–2017, 2 are JPG scans needing OCR)
- 2 midterm parts (2026)

Organization type: **lecture-based** (11 verified lectures).

---

## 4. Proposed Technology Stack

| Layer | Selection | Version |
|---|---|---|
| Framework | Next.js | 16.x (static export) |
| React | React | 19.x |
| Language | TypeScript | 5.x |
| Styling | Tailwind CSS | 4 |
| UI primitives | shadcn/ui | latest |
| Icons | lucide-react | latest |
| Animation | Motion | latest |
| Persistence | Dexie + IndexedDB | latest |
| localStorage | preferences only | — |
| PDF viewer | @embedpdf/react-pdf-viewer | latest |
| PDF generation | Typst | latest stable |
| Charts | Recharts | latest |
| Validation | Zod | 4.x |
| Dates | date-fns | 4.x |
| Unit test | Vitest | 4.x |
| E2E | Playwright | latest |

**Explicitly excluded:** GraphQL/tRPC/gRPC, auth libraries, analytics/GA4, AI grading, Puppeteer/wkhtmltopdf, localStorage as primary DB.

---

## 5. Architecture (Condensed)

**Per-feature directory structure** (non-negotiable, every file < 150 lines):

```
src/features/<feature>/
├── api/<feature>Controller.ts
├── domain/<feature>Service.ts
├── persistence/{Repository,RepositoryImpl}.ts
├── validation/<feature>Validator.ts
├── ui/use<Feature>ViewModel.ts
├── ui/<Feature>Page.tsx
├── ui/components/
├── <feature>.types.ts
├── <feature>.api.ts
├── <feature>.mapper.ts
└── __tests__/
```

**Subject-extensibility:** New subjects added via `data/subjects/<id>.subject.json` + content datasets — zero new page code per subject.

**12 separated responsibilities:** UI, subject config, content catalog, original docs, study guides, questions, exams, generation tools, exam engine, persistence, results, PDF generation.

---

## 6. Data Model (Condensed)

- **Content:** SubjectConfig, Chapter, Lecture, MaterialRef, StudyGuideRef, ExamRef, Question (MCQ/MSQ/T/F/essay, extensible).
- **Student (Dexie):** ExamSession, ExamResult (immutable snapshot), GeneratedExamSpec, SavedQuestion, StudyProgress.
- **Settings (localStorage):** theme, sidebar, first-visit only.
- All questions validated by Zod at ingestion. Stable IDs. No duplication.

---

## 7. Content Ingestion Pipeline

12-step workflow: inventory → extract → identify boundaries → map to lectures → extract questions → detect duplicates → manifests → validate. Scanned JPGs get OCR + visual inspection. Raw `content/` never touched by app; processed data flows `content/` → `data/` → `web/public/`.

---

## 8. Study Guides & PDF Generation

- Visual Study Guides are separate from Original Materials (never replace originals).
- Per-chapter: establish range → coverage map → explain (varied formats) → supplement → Officer diagrams → validate → Typst PDF → publish.
- **Typst selected** over HTML→PDF/Playwright for academic typesetting, reproducibility, lighter build.

---

## 9. Navigation & Screens (18)

Home (subject grid) → Subject workspace (persistent sidebar, Cairo countdown) → Materials / Study Guides / Exams (Midterms/Finals/Mocks expandable) / Practice (by chapter/lecture, saved) → Exam setup → Practice/Simulation/Question → Results + review → Saved questions. Responsive: sidebar → drawer on mobile.

---

## 10. Main Risks

| Risk | Mitigation |
|---|---|
| Next.js 16 breaking changes | Read dist docs before coding; pin versions; build test in CI |
| EmbedPDF integration | Pin viewer + pdfjs-dist; test zoom/search/thumbnails/a11y |
| Dexie quota/private mode | In-memory fallback; export/import; test private browsing |
| OCR errors on scanned exams | Visual inspection; never fabricate page refs |
| Syllabus scope creep | syllabus.txt is authority; validation test checks bounds |
| OS started before CAO validated | Hard gate at Phase 5 |

---

## 11. Roadmap (Condensed)

| Phase | Sprints | Focus |
|---|---|---|
| 0 | — | Discovery & research (this deliverable) |
| 1 | 1–3 | Foundation: scaffold, subject selection, workspace, materials + PDF viewer |
| 2 | 4–7 | CAO content: ingestion, question bank, study guides (Typst), practice selection |
| 3 | 8–12 | Exam engine: setup, practice, essay, simulation, timers, persistence |
| 4 | 13–15 | Results + review: immutable snapshots, timing breakdown, saved questions |
| 5 | 16–18 | Generated exams: seeded mocks, chapter-specific, 2-hour exams |
| 5 (val) | 19 | Complete CAO validation — **gate before OS** |
| 6 | — | Operating Systems (config addition only, after approval) |
| 7 | — | Future subjects (Math III, ASE, ADS, Algorithms) |

---

## 12. Deliverables Created

```
docs/research/
  reference-repository-analysis.md   (full reference repo analysis)
  technology-evaluation.md           (stack evaluation)
docs/architecture/
  system-architecture.md             (pattern + structure + data flow)
  data-model.md                      (content + student entities)
  folder-structure.md                (repo layout + per-feature contract)
  content-schema.md                  (Zod schemas)
  persistence-design.md              (Dexie schema, migrations, export/import)
docs/content-pipeline/
  ingestion-process.md               (12-step ingestion)
  study-guide-generation.md          (Typst PDF workflow)
docs/design/
  navigation.md                      (18 screens, sidebar, countdown)
  design-system.md                   (tokens, components, a11y)
docs/implementation/
  roadmap.md                         (19-sprint vertical slice plan)
  risk-register.md                   (technical/content/process risks)
summary.md                           (this document)
```

---

## Next Step

Please review this architecture plan and tell me what changes you'd like:

1. **Requirements** — add/remove features, adjust scope
2. **Architecture** — change pattern, stack, or structure
3. **Priority order** — reorder vertical slices / sprints
4. **Tech choices** — swap a library or database

Once approved, I'll finalize `docs/implementation/progress.md` and hand off to `stacksmith` to begin Sprint 1 (app scaffold + subject selection).
