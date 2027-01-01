# Architecture Decision Record

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Date:** 2026-12-29
**Status:** All decisions below are **Accepted** and reflected in the implementation.

Decisions that changed during implementation (for example, the move from shadcn/ui and
Motion in the Phase 0 plan to a project-owned UI kit) are recorded with their final outcome.

---

## ADR-01 — MVVM rich client with a content-driven modular monolith

- **Context:** The exam engine is highly interactive (timers, per-question timing, pause/
  resume, self-assessment, seeded generation) and the product must add subjects without new
  code.
- **Decision:** Next.js App Router static UI organised by feature (`src/features/<name>/`),
  with pure domain logic in `src/lib/*` and content-driven configuration in `data/`.
- **Consequences:** No API/controller layer (there is no server); logic modules are directly
  unit-testable; features own one directory; a few large components exceed the 150-line
  guideline (documented in `progress.md`).
- **Rejected:** Server-rendered MVC (round-trips, no backend allowed); Clean Architecture
  layering (ceremony without payoff); microservices (no backend/team split).

## ADR-02 — Next.js 16 static export + React 19 + TypeScript + Tailwind 4

- **Decision:** Next.js 16 with `output: "export"`, `trailingSlash: true`,
  `images.unoptimized`, `turbopack.root` pinned to `web/`; React 19.2.4; TypeScript 5;
  Tailwind 4 via `@tailwindcss/postcss`.
- **Consequences:** `web/out/` contains all HTML/JS/CSS plus `/content/...` PDFs and
  `pdfium.wasm`; dynamic routes are enumerated with `generateStaticParams`; `/take` and
  `/results` are client shells using `useSearchParams` inside `<Suspense>`. `next start` is
  not applicable, so a tiny static server (`web/scripts/serve-out.mjs`) serves the export
  for E2E.
- **Security update:** Next.js was bumped from 16.2.7 to **16.5.3** (and matching
  `eslint-config-next`) after `npm audit` flagged critical advisories affecting App Router
  builds; final `npm audit` reports 0 vulnerabilities. Dependency versions verified via `npm view` / registry.

## ADR-03 — Dexie/IndexedDB (`qb-prep`) as the only student store

- **Decision:** All student state (sessions, results, generated papers, saved questions,
  progress, settings table) lives in IndexedDB via Dexie 4, with schema versions 1 and 2 and
  an `.upgrade()` migration; **no localStorage**.
- **Consequences:** Survives refresh, supports migrations, export/import and immutable
  snapshots; clearing site data loses progress (documented; backup mitigates).
- **Rejected:** localStorage (quota, no migrations; reference repo approach), remote DB
  (no backend/accounts), raw IndexedDB (verbosity).

## ADR-04 — EmbedPDF viewer with self-hosted PDFium

- **Decision:** `@embedpdf/react-pdf-viewer` loaded via `next/dynamic` (`ssr: false`),
  `pdfium.wasm` copied from the package into `public/` by `copy-pdf-worker.mjs`, absolute
  `wasmUrl`, editing tool categories disabled, light theme, `tabBar: "never"`.
- **Consequences:** No CDN/external fonts; dual-use for originals and study guides; JPG/PDF
  materials open in the same viewer; automated E2E does not assert canvas rendering (manual
  QA).

## ADR-05 — Typst for Study Guide PDFs

- **Decision:** Author guides in Typst 0.15.1 with a shared template
  (`scripts/study-guide-generation/typst/lib/guide.typ`); compile with
  `npm run build:guides -- <id>` into `data/study-guides/coa/pdfs/`; sync copies to the app.
- **Consequences:** Deterministic, native vector diagrams/math, small toolchain; Typst is
  required only to rebuild guides; HTML→PDF (Playwright) rejected as primary (browser
  bundle, less academic typesetting).

## ADR-06 — No backend, no auth, no analytics; static hosting only

- **Decision:** No accounts, tokens, cookies, remote DB, analytics or external network calls.
  Privacy line printed in the sidebar; student data never leaves the browser.
- **Consequences:** Backup JSON is the only export path; content security reduces to XSS
  containment (React escaping, `react-markdown` with raw HTML disabled) and Zod-validated
  imports.

## ADR-07 — Subjects as configuration + datasets; subject code IDs

- **Decision:** Subject key `coa` (computer architecture) and `os` (operating systems) is used
  everywhere: `data/**/coa`, `data/**/os`, `subjects/coa`, `subjects/os`, `/subjects/<id>/…`,
  question ids `<id>-…`.
  Adding a subject means adding `data/subjects/<id>.subject.json` plus datasets — no code.
  **Update (2026-12-31):** `os` graduated from the coming-soon placeholder to a fully shipped
   second subject (7 chapters, 7 Typst guides, 371 questions, 8 historical papers, mixed
  objective+written mock template); the same config-driven flow required no page-code changes,
  confirming the decision. Per-subject `exam-structure.json` files were added to record each
  subject's real paper format.
  `web/scripts/sync-content.mjs` copies `data/` + `subjects/` into `web/src/content` and
  `web/public/content` and writes a typed registry (`src/content/index.ts`).
- **Consequences:** Generated content is gitignored and rebuilt by pre-hooks; raw uploads
  live under `subjects/` (renamed from `content/` to avoid confusion with Next's
  conventions and to match subject IDs).

## ADR-08 — Project-owned accessible UI kit instead of shadcn / Base UI / Motion / Recharts / date-fns

- **Context:** The Phase 0 plan proposed shadcn/ui, Base UI, vaul, sonner, motion,
  next-themes, date-fns and Recharts. The actual interface needs a small set of primitives
  in a paper/ink design that shadcn's default token system does not fit, and several
  proposed libraries would ship unused weight.
- **Decision:** Build `Button`, `Badge`, `Dialog` (native `<dialog>`), `Field`/inputs,
  `PageHeader`, `LoadingBlock`, `EmptyState`/`ErrorState`, `Markdown` with
  `class-variance-authority`, `clsx`, `tailwind-merge` and `lucide-react`. Remove the unused
  dependencies from `web/package.json` (including `pdfjs-dist`). Formatting/timers use
  `Intl.DateTimeFormat` and a small `useNow` hook; results render stat rows without charts.
  Animations are two CSS transitions, respecting `prefers-reduced-motion`.
- **Consequences:** Smaller install/lockfile, fewer supply-chain surfaces, full design
  control; we own accessibility details (mitigated by native `<dialog>` and a11y patterns).
- **Rejected:** shadcn/ui + Base UI (token mismatch, unused primitives), Motion (unnecessary
  for the restrained motion), Recharts (charts not needed), date-fns (only a few helpers,
  `Intl` suffices).

## ADR-09 — Data-driven seeded mock generation with tiered eligibility

- **Decision:** Mock templates (`final` 6 slots/120 min, `midterm` 4 slots/60 min) are data
  in `data/exams/coa/index.json`. `lib/mocks.ts` deterministically picks one question per
  slot using `mulberry32(hashSeed(seed|template|scope))` and tiers (essay ≥ 5 on topic →
  essay on topic → any on topic → essay ≥ 5 → anything). Predefined mocks `mock-001..003`
  store seeds 1001–1003 and empty `questionIds` (generated at runtime). Builder mocks are
  persisted as `GeneratedExamRecord`s with their seed, scope and `bankVersion`.
- **Consequences:** Same seed + template + scope → same paper; validator guarantees every
  slot has eligible essays; UI surfaces fallback picks; exam question ids for mocks are
  never stored in the static index.

## ADR-10 — Playwright runs against the static export via a bundled static server

- **Decision:** `web/scripts/serve-out.mjs` serves `out/` on `127.0.0.1:3100` (index.html
  resolution for trailing slashes, 404 fallback, MIME map incl. `.wasm`, path traversal
  guard). `playwright.config.ts` starts it as `webServer`; `pretest:e2e` builds first.
- **Consequences:** E2E proves the real static artefact works (no Next runtime); works in CI
  after `npm run build`; server is ~90 lines and not part of the shipped product.

## ADR-11 — Question schema: polymorphic `type`, honest source refs, coverage matrix

- **Decision:** `{ type: "mcq" | "msq" | "true_false" | "essay" }` discriminated union with
  strict Zod schemas; every question needs a source locator and topics from the generator
  vocabulary; essays carry `modelAnswer`, `markingScheme` summing to `marks`,
  `commonMistakes`; bank assembled from `parts/*.json`; `coverage-matrix.json` generated by
  `--coverage`. Historical questions map 1:1 to verbatim transcriptions; duplicates
  (`final-2012` → `final-2011`) share ids.
- **Consequences:** Extensible to future types without touching existing data; validation
  rules in `docs/content-pipeline/validation-rules.md` are enforced in CI; partial essay
  credit is a self-assessment (0.5 × marks) rather than AI grading.

## ADR-12 — Files over 150 lines are a documented exception, not a rule breach

- **Context:** The planning phase targeted < 150 lines per file.
- **Decision:** Keep the guideline for new files, but allow cohesive components/modules
  that would fragment badly if split artificially. Current exceptions (11 files):
  `take-session.tsx` (578), `results-view.tsx` (416), `question-review.tsx` (311),
  `exam-setup.tsx` (297), `mock-builder.tsx` (263), `option-list.tsx` (211),
  `types.ts` (215), `backup-dialog.tsx` (195), `backup.ts` (180), `essay-response.tsx` (174),
  `session.ts` (157). Logic is already extracted to pure `lib/*` modules where practical.
- **Consequences:** Further refactoring can split these along existing seams (e.g. results
  summary/timing/review sections) without API changes.
