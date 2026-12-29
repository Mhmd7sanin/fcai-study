# Technology Evaluation

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Date:** 2026-12-29 (final); started 2026-12-27
**Status:** Implemented — this document records the evaluated options, the **final** stack as
shipped, and where the final choices differ from the initial Phase 0 proposal.

The initial proposal (2026-12-27) was validated against the reference repository and then
revised during implementation. Rejected or dropped items are listed explicitly so the
history is honest. Exact versions are those installed from the lockfiles at release.

---

## 1. Final Stack (as shipped)

| Layer | Selection | Installed version | Reason |
|---|---|---|---|
| Framework | Next.js (App Router, static export) | `16.5.3` | Prerendered static HTML + client islands; `output: "export"` |
| UI runtime | React / React DOM | `19.2.4` | Reference-validated; server components for static pages |
| Language | TypeScript | `5.9.3` (web) / `7.1.2` (root tooling) | Types across app, tests and content scripts |
| Styling | Tailwind CSS 4 (`@tailwindcss/postcss`) | `4.3.5` | Token-driven `@theme` in `globals.css` |
| UI primitives | Project-owned kit (`web/src/components/ui/`) + `class-variance-authority`, `clsx`, `tailwind-merge` | cva `0.7.x`, clsx `2.1.x`, tw-merge `3.6.x` | Native `<dialog>`, accessible defaults, paper/ink tokens (ADR-08) |
| Icons | `lucide-react` | `1.96.0` | Consistent, tree-shakable SVG icons |
| Persistence | Dexie / IndexedDB (`qb-prep`) | `4.4.7` | Versioned schema + migrations + export/import; no localStorage |
| PDF viewer | `@embedpdf/react-pdf-viewer` + self-hosted `pdfium.wasm` | `^2.14.3` | Zoom/search/thumbnails/fullscreen, same viewer for originals & guides |
| Markdown | `react-markdown` + `remark-gfm` (raw HTML disabled) | `10.1.x` / `4.0.x` | Safe rendering of question text, model answers, explanations |
| Validation | Zod | `4.6.7` (root + web) | Strict schemas for content, backup import and tests |
| PDF generation | Typst CLI (external, not an npm dep) | `0.15.1` locally | Academic typesetting for visual study guides (ADR-05) |
| PDF inspection | `pdf-lib` (root devDep) | `1.17.1` | Real page-count verification in `validate:content` |
| Unit / integration tests | Vitest + jsdom + Testing Library + `fake-indexeddb` | Vitest `4.1.12`, jsdom `29.1.1`, RTL `16.3.3` | Fast TS-native tests, real Dexie via fake IndexedDB |
| E2E tests | Playwright (Chromium) | `1.66.1` | Runs against the built export served by `serve-out.mjs` |
| Lint | ESLint 9 + `eslint-config-next` | `9.39.5` / `^16.5.3` | `--max-warnings 0` in CI |
| Build / deploy | `next build` → `web/out/` static files | — | Any static host; no runtime backend |
| Content tooling scripts | `tsx` | `4.23.16` | Runs `scripts/**/*.ts` on Node 22/24 |

`web/package.json` dependency list is deliberately small: 12 runtime deps, 17 dev deps.

---

## 2. What Changed vs. the Initial Proposal (and Why)

| Initial proposal | Final decision | Why |
|---|---|---|
| shadcn/ui + Base UI + vaul + sonner | **Removed**; project-owned UI kit | The paper/ink design does not fit shadcn's token system; native `<dialog>` covers modals/drawer; unused primitives removed (ADR-08) |
| Motion (framer-motion) | **Removed**; two CSS transitions | Only dialog entrance + chevron rotation needed; honours `prefers-reduced-motion`; avoids a heavy dependency |
| Recharts (analysis charts) | **Removed**; stat rows in results | Charts were not required for the 18 screens; results use typographic summary + timing stats |
| date-fns v4 | **Removed**; `Intl.DateTimeFormat` + small helpers | Only timezone formatting and date math were needed; `Intl` handles `Africa/Cairo` natively |
| `pdfjs-dist` pin + `pdf.worker.min.mjs` | **Removed**; EmbedPDF ships its own engine | `@embedpdf/react-pdf-viewer` needs only `pdfium.wasm` (copied by `copy-pdf-worker.mjs`); duplicate pdf.js dependency removed |
| localStorage for preferences | **Not used at all** | Settings table lives in Dexie (`settings: "key"`); one store only |
| `next build --webpack` | Plain `next build` (Turbopack default in 16.5) | Turbopack is the default builder; build passes without the flag; `turbopack.root` pinned in `next.config.ts` |
| Next.js ^16.2.7 | **`^16.5.3`** (+ matching `eslint-config-next`) | `npm audit` flagged critical advisories in the earlier 16.2 line; after the bump `npm audit` reports 0 vulnerabilities |
| `content/Computer arch/` raw folder | `subjects/coa/` | Subject-code folder naming (`coa`) used everywhere; `content/` avoided next to `web/src/content` generated |
| Question fields `questionType`, `thinkingMs`, `examSessions` | `type` (discriminated union), `timeSpentMs`, `sessions` table | Cleaner schema with strict Zod validation; field names documented in `docs/architecture/data-model.md` |
| Study guide source `ch1-introduction.typ` | `ch1-computer-abstractions.typ` (+ ch2/ch4/ch5) | Matched the textbook chapter titles; 4 guides compiled |

---

## 3. Options Evaluated and Rejected

| Area | Rejected | Reason |
|---|---|---|
| App model | Server-rendered MVC, API routes, server actions | No backend allowed; static export requirement |
| Persistence | localStorage only; raw IndexedDB; remote DB | Quota/migrations/export needs; "no remote student database" |
| PDF viewer | Raw pdf.js integration; iframe embed | More code for the same features; iframe gives no search/zoom control; PDF.js WASM via EmbedPDF handles both |
| PDF generation | HTML→PDF via Playwright; wkhtmltopdf; `window.print()` | Heavier (Chromium bundle), less precise academic typesetting, unmaintained; Typst chosen |
| Validation | Hand-written checks only | Zod gives strict, typed schemas shared with tests; semantic rules layered on top |
| Seeded randomness | `Math.random`, external faker libs | Determinism required: FNV-1a hash + `mulberry32` in ~40 lines, no dependency |
| Date handling | date-fns / moment | Unneeded weight; `Intl` suffices |
| Charts | Recharts | Not needed by the specified screens; the analysis dashboard of the reference is not part of this product |
| E2E runtime | `next start` | Not available for static export; `web/scripts/serve-out.mjs` serves `out/` exactly as static hosting would |

---

## 4. Compatibility & Security Notes

- Next `16.5.3` × React `19.2.4` × `eslint-config-next ^16.5.3` — matched versions.
- `@embedpdf/react-pdf-viewer ^2.14.3` with `pdfium.wasm` from the same package copied to
  `web/public/pdfium.wasm`; loaded with `wasmUrl` as an absolute URL and `dynamic(..., {
  ssr: false })`.
- Zod 4 is used in two places with different minor ranges: root `4.6.7` (content scripts)
  and web `4.6.7` resolved from `^4.4.3` — no schema incompatibility (schemas are separate).
- `vitest 4.1.12` requires Node 20+; CI uses Node 22; locally developed on Node 24.
- `npm audit` result at release: **0 vulnerabilities** in `web/` (Next.js bump was the only
  required fix). Root devDeps are tooling-only.
- Browsers: modern Chromium/Firefox/Safari (ES2022, WASM, IndexedDB, `:has`-free CSS,
  `dialog` element).

---

## 5. Explicitly Excluded

No GraphQL / tRPC / gRPC; no Server Actions for data; no auth library (no accounts); no
analytics/GA4 or error tracking; no AI grading; no external fonts or CDNs (system font
stacks only); no dark theme (light paper theme only); no service worker / offline PWA (the
static files are cacheable by the host's normal headers).
