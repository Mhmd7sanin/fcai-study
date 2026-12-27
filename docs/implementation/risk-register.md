# Risk Register

**Project:** Professor-Based Exam Preparation & Study Platform  
**Date:** 2026-12-27  
**Status:** Proposed

---

## Technical Risks

| # | Risk | Likelihood | Impact | Mitigation |
|---|------|-----------|--------|------------|
| T1 | Next.js 16 breaking changes (per AGENTS.md) | High | High | Read `node_modules/next/dist/docs/` before coding; pin exact versions; build test in CI |
| T2 | EmbedPDF React integration / version drift | Medium | Medium | Pin `@embedpdf/react-pdf-viewer` + matching `pdfjs-dist`; test zoom/search/thumbnails/fullscreen/a11y |
| T3 | Dexie IndexedDB quota / private-mode failure | Medium | Medium | Graceful degradation (in-memory fallback); export/import; test in private browsing |
| T4 | Typst learning curve / layout bugs | Medium | Medium | Start with simple study guide; iterate; keep Playwright HTML→PDF as fallback |
| T5 | OCR errors on scanned exams (2011.jpg, 2017.jpg) | Medium | Medium | Visually inspect OCR output; never fabricate page refs; flag low-confidence |
| T6 | Large textbook PDF (~23MB) extraction performance | Medium | Medium | Per-page extraction; stream; don't load whole doc in memory |
| T7 | Browser clear destroys student progress | High | High | Dexie + export/import; document that clearing site data removes progress |
| T8 | Static export route constraints (Next 16) | Medium | Medium | Verify all dynamic routes (`[id]`, `[pdf]`) work in static export; prerender where possible |

## Content Risks

| # | Risk | Likelihood | Impact | Mitigation |
|---|------|-----------|--------|------------|
| C1 | Inaccurate question extraction from exams | Medium | High | Zod validation; content-integrity tests; human review of sample |
| C2 | Fabricated page references | Low | High | Rule: never fabricate; sourcePage optional; audit scripts flag missing |
| C3 | Syllabus scope creep (content beyond ch1/ch2/ch4/ch5 ranges) | Medium | High | syllabus.txt is authority; validation test checks chapter/section bounds |
| C4 | Duplicate questions across exams mislabeled as new | Medium | Medium | Stem deduplication; `appearances[]` tracking; repetition analysis |
| C5 | Wrong answer keys propagated | Medium | High | Cross-check against original PDFs; validation scripts; report mechanism |
| C6 | Study guide diagrams technically incorrect | Medium | Medium | Officer review; Arch-dev-planner sign-off before publish |
| C7 | External research expands course scope | Low | Medium | Prob research is supplementary; textbook scope controls |

## Process Risks

| # | Risk | Likelihood | Impact | Mitigation |
|---|------|-----------|--------|------------|
| P1 | OS subject started before CAO validated | Low | High | Hard gate: Phase 5 completion report required before Phase 6 |
| P2 | Multiple agents making conflicting decisions | Low | High | arch-dev-planner is sole architecture arbiter; all changes via ADR |
| P3 | Fake content for remaining subjects | Low | High | Explicitly prohibited; no fake exam data |
| P4 | Documentation drift from implementation | Medium | Medium | Update docs on every ADR; docs must match shipped features |
| P5 | Design quality sacrificed for speed | Medium | Medium | Design system established before pages; visual QA per screen |

---

## Risk Review Cadence

Reviewed at the end of every sprint. Risks with Likelihood ≥ Medium and Impact ≥ High require an active mitigation owner and a checkpoint in the next sprint plan.
