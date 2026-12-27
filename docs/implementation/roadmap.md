# Phased Implementation Roadmap

**Project:** Professor-Based Exam Preparation & Study Platform  
**Pattern:** Vertical slicing — one complete feature per sprint  
**Date:** 2026-12-27  
**Status:** Proposed

---

## Sprint Point Convention

- **First slice (Sprint 1):** 13 pts — pays for scaffold, CI, first migration, first deploy.
- **Subsequent slices:** 3–8 pts — patterns established, schema exists.
- Each sprint delivers user-visible value end-to-end: schema → API → UI → deploy.
- Every feature flagged until QA signs off.
- Every code file < 150 lines.

---

## Phase 0 — Discovery & Research (Complete)

Deliverables (this phase):
- [x] Reference repository analysis (`docs/research/reference-repository-analysis.md`)
- [x] Technology evaluation (`docs/research/technology-evaluation.md`)
- [x] System architecture (`docs/architecture/system-architecture.md`)
- [x] Data model (`docs/architecture/data-model.md`)
- [x] Folder structure (`docs/architecture/folder-structure.md`)
- [x] Ingestion process (`docs/content-pipeline/ingestion-process.md`)
- [x] Study guide generation (`docs/content-pipeline/study-guide-generation.md`)
- [x] Navigation & screens (`docs/design/navigation.md`)
- [x] Risk register (`docs/implementation/risk-register.md`)
- [x] Agent capability inventory

**Gate:** Architecture reviewed and approved before Phase 1 implementation.

---

## Phase 1 — Foundation (Sprints 1–3)

**Subject:** Computer Architecture and Organization

| Sprint | Feature | Points | Schema | Demo |
|--------|---------|--------|--------|------|
| 1 | App scaffold + subject selection | 13 | `SubjectConfig` (subjects table) | Home page shows CAO + OS(coming soon); click opens workspace |
| 2 | Subject workspace + sidebar + countdown | 5 | `examSchedule` | Cairo countdown; sidebar Study/Exams/Practice groups |
| 3 | Original Materials + EmbedPDF viewer | 8 | `MaterialRef` | List textbook/lectures/labs/exams; view PDF with `?page=N`, zoom, thumbnails |

**Phase 1 exit criteria:**
- Static export builds and deploys
- Dexie schema v1 + migrations in place
- Home → subject workspace → materials → PDF viewer works end-to-end
- No fake data; all content from real `content/Computer arch/` files

---

## Phase 2 — Computer Architecture Content (Sprints 4–7)

| Sprint | Feature | Points | Schema | Demo |
|--------|---------|--------|--------|------|
| 4 | Content ingestion pipeline | 8 | `inventory`, extraction scripts | Scripts inventory `content/Computer arch/`; produce `data/` manifests |
| 5 | Question bank + validation | 8 | `Question` (MCQ/MSQ/T/F/essay) | Validated question bank from midterms/finals/labs; coverage matrix |
| 6 | Visual Study Guides (Typst PDF) | 8 | `StudyGuideRef` | Chapter 1 study-guide PDF published; viewable in viewer |
| 7 | Chapter/lecture practice selection | 5 | `PracticeScope` | Select chapter/lecture; list its questions |

**Phase 2 exit criteria:**
- All CAO source material ingested and validated
- Coverage matrix shows full syllabus coverage
- Study-guide PDF generated and published
- Question bank extractable from real exams (no fake questions)

---

## Phase 3 — Examination Engine (Sprints 8–12)

| Sprint | Feature | Points | Schema | Demo |
|--------|---------|--------|--------|------|
| 8 | Exam setup screen | 5 | `ExamSession` | Setup: name, type, count, duration, modes, Start button |
| 9 | Practice mode (MCQ/MSQ/T/F) | 8 | `StudentAnswer` | One question at a time; check → reveal + explanation |
| 10 | Essay questions + self-assessment | 8 | `EssayQuestion` | Writing workspace; reveal solution; self-assess Correct/Partial/Incorrect |
| 11 | Exam simulation + timers | 8 | `deadlineAt`, `thinkingMs` | Timed simulation; no reveal until submit; per-question timing |
| 12 | Pause/resume + local persistence | 8 | Dexie persistence | Refresh mid-exam; resume; deadline survives refresh |

**Phase 3 exit criteria:**
- All 4 question types work in both modes
- Timers accurate (monotonic, persisted deadline)
- Session survives refresh
- Results page shows summary + timing + breakdown

---

## Phase 4 — Results & Review (Sprints 13–15)

| Sprint | Feature | Points | Schema | Demo |
|--------|---------|--------|--------|------|
| 13 | Results page | 8 | `ExamResult` (immutable snapshot) | Summary, score, percent, correct/incorrect/unanswered |
| 14 | Question timing + breakdown | 5 | `thinkingMs` per question | Per-question time; fastest/slowest; filter/sort |
| 15 | Historical attempt review + saved questions | 8 | `SavedQuestion` | Reopen completed attempt; unchanged after bank update; bookmark questions |

**Phase 4 exit criteria:**
- Finished attempt snapshot immutable
- Historical results unchanged when question bank updates
- Saved questions persist

---

## Phase 5 — Generated Exams (Sprints 16–18)

| Sprint | Feature | Points | Schema | Demo |
|--------|---------|--------|--------|------|
| 16 | Professor-style analysis + distributions | 8 | `GeneratedExamSpec` | Analyze historical exams; produce question distributions |
| 17 | Seeded mock generation (2-hour) | 8 | `GeneratedExamSpec` | Same seed → same questions; chapter-specific mock |
| 18 | Mocks in sidebar + practice/simulation | 5 | `ExamRef` (mock type) | Generated Mocks appear under Mocks group; launchable |

**Phase 4 exit criteria:**
- Deterministic seeded generation
- Two-hour generated exams
- Chapter/lecture-specific generation
- Both modes supported

---

## Phase 5 — Complete Computer Architecture Validation (Sprint 19)

| Activity | Demo |
|----------|------|
| Complete all core flows | Home → workspace → materials → study guides → exam → results |
| Verify source coverage | Coverage matrix fully green |
| Validate study PDFs | Typst output reviewed |
| Verify professor-style questions | Historical distribution matched |
| Test local persistence | Refresh/resume/export-import |
| Test responsive layouts | Desktop + tablet + mobile |
| Run complete test suite | Unit + integration + E2E all green |
| Architecture expansion review | Confirm OS can be added via config only |

**Gate:** Completion report + approval required before Phase 6 (Operating Systems).

---

## Phase 6 — Operating Systems (Only after Phase 5 approval)

| Activity | Notes |
|----------|-------|
| Ingest OS source materials | From `content/operating-systems/` |
| Analyze OS textbook/lectures/exams | Same ingestion pipeline |
| Generate OS study guides | Same Typst pipeline |
| Generate OS questions | Same question bank schema |
| Configure OS exams | Same subject config model |
| Validate OS subject | Same Phase 5 validation |

**Constraint:** OS is a content/config addition only — no CAO-specific application logic duplicated.

---

## Phase 7 — Future Expansion (Prepared, not implemented)

Architecture ready for:
- Mathematics III
- Advanced Software Engineering
- Advanced Data Structures
- Algorithms
- Other departments

Each new subject = `data/subjects/<id>.subject.json` + content datasets. No new page components.

---

## Sprint Cadence

- **Length:** 2 weeks per sprint
- **Days 1–2:** Schema + types (migration, validation)
- **Days 2–5:** API + service (repository, controller)
- **Days 5–8:** UI (ViewModel, page, components)
- **Days 8–10:** Tests + integration (unit, integration, E2E, feature flag)
- **Days 10–12:** Review + deploy (code review, staging, demo)

**First ship:** Sprint 1 — Subject selection + workspace shell.

---

## Definition of Done (per sprint)

- [ ] Schema migration runs both ways
- [ ] Zod validation on all content
- [ ] Unit + integration + E2E tests pass
- [ ] Feature behind flag until QA sign-off
- [ ] Deployed to staging
- [ ] Demoed to stakeholder
- [ ] Documentation updated (`docs/implementation/progress.md`)
