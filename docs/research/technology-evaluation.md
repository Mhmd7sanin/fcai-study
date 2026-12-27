# Technology Evaluation

**Project:** Professor-Based Exam Preparation & Study Platform  
**Date:** 2026-12-27  
**Status:** Proposed stack (validated against reference repo + requirements)

---

## 1. Frontend

### Primary choice: Next.js 16 App Router + React 19 + TypeScript

**Rationale:**
- Directly validated by the reference repository (`web/package.json`: Next 16.2.7, React 19.2.4).
- Static export support (`next build --webpack` → `out/`) satisfies the "static hosting, no runtime backend" requirement.
- App Router gives us route-based layout grouping (subject workspace, exam setup, practice, results, PDF viewer).
- Server components for content catalog loading; client components for the interactive exam engine.

**Version note:** Next 16 has breaking changes (per `AGENTS.md` in reference). Must read `node_modules/next/dist/docs/` before writing code. Pin exact versions; do not drift.

### Styling: Tailwind CSS v4 + shadcn/ui

**Rationale:**
- Reference uses Tailwind 4 + shadcn/ui (`@base-ui/react`, `vaul`, `sonner`, `class-variance-authority`, `clsx`, `tailwind-merge`).
- shadcn gives us accessible primitives (dialog, drawer, sidebar, dropdown-menu, radio-group, switch, separator, etc.) — essential for accessibility requirements.
- Tailwind-merge + cva for consistent design-token variant API.

### Icons: Lucide React

**Rationale:** Reference standard; consistent, tree-shakable, accessible SVG icons.

### Animation: Motion (framer-motion successor)

**Rationale:** Project explicitly asks to investigate Motion. Use restrained animations only (navigation transitions, panel open/close, question transitions, answer feedback, loading states). Install `motion` latest stable. Avoid decorative/excessive animation.

---

## 2. Local Persistence

### Primary: Dexie + IndexedDB

**Rationale:**
- Reference uses localStorage only (~5MB quota, no migrations, no export/import). Our platform must store attempts, results, time-per-question, bookmarks, saved questions, study progress — exceeding localStorage safely and requiring schema migrations.
- Dexie is the most mature, TypeScript-friendly IndexedDB wrapper (official React tutorial exists).
- Supports versioned stores, migrations, bulk operations, and observable queries.

**localStorage (secondary):** Tiny preferences only (theme, sidebar collapsed state, first-visit flags). Never attempts/results/large datasets.

### Not selected: raw IndexedDB, localStorage-only, remote DB

- raw IndexedDB: too verbose, no TS niceties.
- localStorage-only: fails scale/migration/export requirements.
- remote DB: violates "no accounts, no remote student database, no sync" requirement.

---

## 3. PDF Viewer

### Primary: EmbedPDF (`@embedpdf/react-pdf-viewer`)

**Rationale:** Reference uses it successfully. Supports zoom, page navigation, search, thumbnails, responsive sizing, fullscreen, page-specific navigation (`?page=N`), keyboard accessibility. pdf.js worker + wasm served statically.

**Version:** Pin `@embedpdf/react-pdf-viewer` latest stable + `pdfjs-dist` matching version (reference pins `pdfjs-dist: 4.8.69` via override).

**Not selected as primary:** raw pdf.js (more integration work, same underlying engine), basic iframe (explicitly discouraged if proper viewer is better).

---

## 4. Charts

### Primary: Recharts

**Rationale:** Reference uses Recharts for analysis dashboard. Use only where charts genuinely improve understanding (results timing breakdown, per-chapter performance). Not for decoration.

---

## 5. PDF Generation (Study Guides)

Two options investigated:

### Option A — Typst

- Modern typesetting system, PDF + SVG output.
- Strong typography, reproducible, markup-based (not HTML).
- Good Unicode/Arabic support.
- Single binary; CLI-based; automatable in build scripts.
- Less familiar ecosystem than HTML/CSS but purpose-built for scientific/academic documents.

### Option B — HTML → PDF via Playwright

- Precise layout control via HTML/CSS (we already design in HTML/CSS).
- SVG and image support excellent.
- Typography via web fonts.
- Reproducible given pinned Playwright + browsers.
- Heavier dependency (Chromium bundle).

**Recommendation:** Select **Option A (Typst)** as primary for study-guide PDFs.

**Justification:** Study guides are academic documents (headings, definitions, worked examples, diagrams, page numbers, TOC). Typst is purpose-built for this, produces precise reproducible output, and avoids bundling a browser. HTML→PDF via Playwright is kept as a documented fallback only if Typst cannot meet a specific layout need (do not introduce two engines without a real requirement).

**Not selected:** wkhtmltopdf (unmaintained), Puppeteer (heavier than Playwright for this), browser `window.print()` (unreliable pagination).

---

## 6. Schema Validation

### Primary: Zod

**Rationale:** Reference uses Zod ^4.4.3. TypeScript-first, inferred types, good for question schemas, subject config, content manifests. Use for all content validation (ingestion scripts) and runtime API shape validation.

---

## 7. Date/Time

### Primary: date-fns v4

**Rationale:** Reference standard. Used for countdown formatting, duration display, ISO timestamps.

**Timezone:** `Intl.DateTimeFormat` with `Africa/Cairo` for exam countdown (reference `exam-start.ts` already implements zoned-time resolution — reuse pattern).

---

## 8. Testing

| Level | Tool | Rationale |
|---|---|---|
| Unit | Vitest | Reference standard; fast, TS-native |
| Component | React Testing Library + Vitest | Component behavior |
| E2E | Playwright | Browser-level exam flows, timing, persistence, PDF viewer |
| PDF validation | Custom scripts | Page count, text presence, outline |

---

## 9. Build / Deploy

- **Build:** `next build --webpack` static export → `out/`.
- **Deploy:** Any static host (Vercel, Netlify, GitHub Pages, Docker static server, S3+CloudFront). No runtime backend.
- **CI:** ESLint (`--max-warnings 0`), Vitest, `npm audit` fail-on-moderate+ (reference pattern), build test.

---

## 10. Stack Summary (Selected)

| Layer | Selection | Version | Source of evidence |
|---|---|---|---|
| Framework | Next.js | 16.x | Reference + static-export req |
| React | React | 19.x | Reference |
| Language | TypeScript | 5.x | Reference |
| Styling | Tailwind CSS | 4 | Reference |
| UI primitives | shadcn/ui | latest | Reference (accessible) |
| Icons | lucide-react | latest | Reference |
| Animation | Motion | latest | Project requirement |
| Persistence | Dexie + IndexedDB | latest | Upgrade from reference localStorage |
| localStorage | preferences only | — | Preferences only |
| PDF viewer | @embedpdf/react-pdf-viewer | latest | Reference |
| pdf.js worker | pdfjs-dist | pinned to viewer | Reference override pattern |
| Charts | Recharts | latest | Reference |
| PDF generation | Typst | latest stable | Evaluated Option A |
| Validation | Zod | 4.x | Reference |
| Dates | date-fns | 4.x | Reference |
| Unit test | Vitest | 4.x | Reference |
| E2E | Playwright | latest | Project requirement |
| Lint | ESLint | 9.x | Reference |

**Explicitly excluded:** GraphQL, tRPC, gRPC (REST/static only), Next.js Server Actions for data (no backend), any auth library (no accounts), GA4/analytics (no tracking), AI grading (out of scope), Puppeteer/wkhtmltopdf (PDF gen), localStorage as primary DB.
