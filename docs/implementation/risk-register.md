# Risk Register

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Date:** 2026-12-29
**Status:** Living document — reviewed at the CAO release

Risks are rated Likelihood × Impact (Low / Medium / High). Closed items record what actually
happened during implementation so the register stays honest.

---

## Technical Risks

| # | Risk | L | I | Status / Mitigation |
|---|---|---|---|---|
| T1 | Next.js 16 breaking changes / static-export constraints | Med | High | **Closed.** Export works with `output: "export"`, `trailingSlash: true`; every dynamic route uses `generateStaticParams`; `/take` and `/results` use `useSearchParams` inside `<Suspense>`; 73 HTML files built. |
| T2 | Dependency vulnerabilities in the framework line | Med | High | **Closed.** `npm audit` flagged critical advisories in Next 16.2.x → upgraded `next` + `eslint-config-next` to 16.5.3; audit now 0 vulnerabilities. Re-run `npm audit` before future releases. |
| T3 | EmbedPDF integration / WASM asset mismatch | Med | Med | **Closed for loading.** `pdfium.wasm` copied from the same package version (`copy-pdf-worker.mjs`); loaded with absolute `wasmUrl`, `ssr: false`; editing tools disabled. **Residual:** canvas rendering is not asserted in automated tests (manual QA). |
| T4 | Typst toolchain not installed on a build machine | Med | Low | **Accepted.** Typst is only needed to *regenerate* guide PDFs; compiled PDFs are committed in `data/study-guides/coa/pdfs/`. CI does not run Typst. `build:guides` fails loudly if `typst` is missing. |
| T5 | Scanned exams (JPG / mislabelled files) transcribed incorrectly | Med | High | **Mitigated.** Verbatim transcriptions in `data/extraction/coa/exam-transcriptions.md` with explicit notes (2013 Q5 prompt inferred; `Midterm 2026(part1).pdf` is a JPEG; `2012.pdf` = 2011 paper). **Residual:** human proofreading before sign-off. |
| T6 | IndexedDB unavailable / quota exceeded (private mode, storage pressure) | Low | Med | **Mitigated.** All access through `lib/db.ts`/`attempts.ts`; errors surface in dialogs; export/import provides recovery. Clearing site data loses progress — documented in `persistence-design.md`. |
| T7 | Static export E2E needs a server (`next start` unavailable) | High | Med | **Closed.** `web/scripts/serve-out.mjs` serves `out/` on `127.0.0.1:3100`; Playwright `webServer` uses it; 4 specs pass. |
| T8 | Timer drift or cheating the clock via refresh/pause | Med | Med | **Closed by design.** Deadline stored as absolute timestamp; pause extends deadline and accumulates paused time; rehydrate closes stale timing segments; expiry auto-submits; unit tests drive `Date.now()`. |
| T9 | Large components become hard to maintain | Med | Med | **Accepted with record.** 11 files exceed the 150-line guideline (largest `take-session.tsx` 578) — ADR-12; seams documented for later splitting. |
| T10 | Two lockfiles drift / `npm ci` fails in CI | Low | Med | **Closed.** Both lockfiles verified with `npm ci` locally and in CI; CI caches both. |
| T11 | Browser compatibility (WASM, IndexedDB, `<dialog>`, `Intl` timezone) | Low | Med | **Accepted.** Targets modern evergreen browsers; no polyfills; PDF viewer already requires WASM. |

---

## Content Risks

| # | Risk | L | I | Status / Mitigation |
|---|---|---|---|---|
| C1 | Inaccurate question or answer key | Med | High | **Mitigated, residual human review.** Zod strict schemas; semantic validator (option ids, marking-scheme sum, duplicate text, references); essay answers self-assessed by the student; textbook page/section refs. |
| C2 | Fabricated dates/questions/pages | Low | High | **Mitigated.** Real schedule PDF for dates; verbatim exam transcriptions; `validate:content` checks referenced page counts; source locator required on every question. |
| C3 | Syllabus scope creep | Low | Med | **Mitigated.** `excludedSections` (2.8, 2.9) refused by validator; chapters/sections mirror the syllabus; coverage matrix lists gaps/excluded. |
| C4 | Bank too small for mock variety | Med | Med | **Mitigated with warning.** Validator warns when a single-topic slot has < 3 eligible essays; mock generator marks fallback picks in the UI. Current eligible essays ≥ 5 marks: 53. |
| C5 | Duplicate / repeated papers mislabelled | Low | Med | **Handled.** `final-2012` is `duplicateOf: "final-2011"` and shares question ids; duplicate question text rejected by validator. |
| C6 | Study guide technical error or wrong diagram | Med | Med | **Mitigated.** Guide authoring limited to textbook scope; per-chapter coverage notes; `validate:content` checks guide presence + page counts. **Residual:** human technical review before sign-off. |
| C7 | A subject shipped before its content is complete | Low | High | **Guarded.** Subjects stay `coming-soon` (non-interactive card + notice) until datasets, guides and validations are complete; `validate:content` skips coming-soon subjects and enforces completeness for `available` ones. OS was launched through this gate on 2026-12-31; the risk now applies to future subjects. |

---

## Product / Process Risks

| # | Risk | L | I | Status / Mitigation |
|---|---|---|---|---|
| P1 | Docs describe features that don't exist | Med | Med | **Mitigated.** All docs rewritten on 2026-12-29 from the code; `summary.md` marked historical; stale strings (old subject id, wrong exam date, removed libraries) removed. |
| P2 | Raw course materials redistributed or mislicensed | Low | High | **Mitigated.** `NOTICE.md` separates MIT code from non-MIT course/derived content; no affiliation disclaimer. |
| P3 | Student expectation of cloud sync / accounts | Low | Low | **Accepted.** Privacy line in sidebar; backup/restore documented; no accounts by design. |
| P4 | Automated test gaps misread as full coverage | Low | Med | **Documented.** PDF-viewer canvas, timer-expiry E2E, mobile drawer, reduced-motion are manual QA items listed in `testing-strategy.md`. |
| P5 | Future subject onboarding needs code changes | Low | Med | **Guarded by tests.** App routes/components read from the content registry only; `content.test.ts` asserts subjects render from config; OS config exists as proof. |
| P6 | Study-guide rebuild drift (typst version) | Low | Low | **Accepted.** Guides record `generatedAt`; sources committed; rebuild with Typst 0.15.x. |

---

## Review Cadence

Re-review before any release that changes dependencies, the Dexie schema, the question
schema, or adds a subject. Any item rated Medium/High on both axes needs an active mitigation
listed above.
