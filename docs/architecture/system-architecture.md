# System Architecture

**Project:** Professor-Based Exam Preparation & Study Platform  
**Pattern:** MVVM (rich client) + Content-Driven Modular Monolith  
**Date:** 2026-12-27  
**Status:** Proposed (pending review)

---

## 1. Architecture Pattern Decision

**Selected: MVVM (rich client) with a content-driven modular monolith.**

### Why MVVM over MVC / Clean Architecture

| Factor | Decision | Reason |
|---|---|---|
| UI richness | Rich client | Exam engine is highly interactive (one question at a time, checking, timing, pause/resume, exam simulation). Needs ViewModel hooks managing per-session state. |
| Team size | Small (1–2 devs initially) | Clean Architecture's layering overhead is unjustified. MVVM gives separation without ceremony. |
| Lifecycle | 3+ year, subject-extensible | Content-driven modular monolith lets us add subjects via config + data, not new page code. |
| Testability | High | ViewModel hooks are pure-ish JS/TS, unit-testable without DOM. |
| Complexity | Moderate | Exam engine has real domain logic (timing, seeding, resume, modes) — worth isolating in domain/service layer per feature. |

### Why not MVC (server-rendered)
Exam simulation needs client-side timer, per-question thinking time, pause/resume, and local persistence. Server-rendered MVC would force round-trips for every interaction — incompatible with "no runtime backend" and good UX.

### Why not Clean Architecture / Microservices
Over-engineering for a single-subject-first, static, browser-based product. Microservices add operational complexity with zero benefit (no backend, no team split). Re-evaluate if we reach 6+ developers or independent deploy needs.

---

## 2. Content-Driven Modular Monolith Structure

The application is organized by **feature** (vertical slices), not by technical layer. Each feature owns its schema, API, domain, persistence, validation, UI, and tests.

```
src/
├── features/           # One directory per vertical-slice feature
│   ├── auth/           # (not used — no accounts)
│   ├── subjects/       # Subject selection + configuration
│   ├── sidebar/        # Persistent subject workspace sidebar + countdown
│   ├── materials/      # Original Materials (PDF viewer)
│   ├── study-guides/   # Visual Study Guides (generated PDF viewer)
│   ├── exams/          # Historical exam listings + launch
│   ├── practice/       # Chapter/lecture practice selection
│   ├── exam-engine/    # Core exam engine (modes, timing, question types)
│   ├── results/        # Results + review page
│   ├── saved/          # Saved/bookmarked questions
│   └── generated-exams/# Seeded professor-style mock generation
├── shared/             # Cross-feature code
│   ├── kernel/         # Value objects, base types, result types
│   ├── middleware/     # Auth(none), rate-limit(none), logging
│   └── lib/            # date formatting, encryption, http client
├── core/               # Infrastructure
│   ├── database/       # Dexie schema + migrations
│   ├── cache/          # (none needed — static content)
│   └── config/         # App config, subject registry
└── content/            # Build-time content (JSON datasets, copied to public/)
```

### Per-feature directory contract (non-negotiable)

```
src/features/{feature}/
├── api/{feature}Controller.ts        # Route handlers (<100 lines)
├── domain/
│   ├── {feature}Entity.ts            # Business rules, zero deps (<80 lines)
│   └── {feature}Service.ts           # Use cases (<150 lines)
├── persistence/
│   ├── {feature}Repository.ts        # Port interface (<60 lines)
│   └── {feature}RepositoryImpl.ts    # Dexie adapter (<100 lines)
├── validation/
│   └── {feature}Validator.ts         # Zod schemas (<100 lines)
├── ui/
│   ├── use{Feature}ViewModel.ts      # Business hook (<150 lines)
│   ├── use{Feature}ViewController.ts # UI glue hook (<80 lines)
│   ├── {Feature}Page.tsx             # View — pure JSX (<100 lines)
│   └── components/                   # Dumb components (<80 lines each)
├── {feature}.types.ts                # TS types (<80 lines)
├── {feature}.api.ts                  # API client calls (<80 lines)
├── {feature}.store.ts                # Zustand/state slice (<120 lines) — only if cross-component state needed
├── {feature}.mapper.ts               # DTO <-> domain (<60 lines)
└── __tests__/
    ├── {feature}Service.test.ts
    ├── {feature}Validator.test.ts
    └── {feature}Page.test.tsx
```

**Rules:** Every code file < 150 lines. Every feature owns its directory. No horizontal slicing. Every sprint ships user-visible value.

---

## 3. Subject-Extensibility Model

A subject is added via **configuration + content datasets only** — no new page components per subject.

### Subject configuration (`data/subjects/<subject-id>.subject.json`)

```json
{
  "id": "computer-architecture",
  "name": "Computer Architecture and Organization",
  "shortName": "CAO",
  "description": "...",
  "academicYear": "3",
  "departmentId": "computer-science",
  "organizationType": "lecture",   // "lecture" | "chapter" | "mixed"
  "examSchedule": {
    "midterm": [{ "id": "midterm-2026", "title": "Midterm 2026", "pdf": "..." }],
    "final": [{ "id": "final-2025", ... }],
    "examDate": "2027-01-15T10:00:00",
    "examTimezone": "Africa/Cairo"
  },
  "chapters": [ { "id": "ch1", "title": "...", "range": "1.1-1.15" } ],
  "lectures": [ { "id": "lec-01", "title": "...", "pdf": "..." } ],
  "materials": [ ... ],
  "studyGuides": [ ... ],
  "exams": [ ... ],
  "questionBankVersion": 1
}
```

**Relationships supported:**
- Questions → chapters, lectures, sections, source documents
- Exams → questions
- Study guides → source ranges (chapter/lecture sections)
- Materials → original PDFs

**No assumption:** A subject need not have both chapters and lectures. `organizationType` declares which is primary.

---

## 4. Separation of Concerns (12 responsibilities)

| # | Responsibility | Location |
|---|---|---|
| 1 | Application UI | `src/features/*/ui/` + `src/shared/` |
| 2 | Subject configuration | `core/config/` + `data/subjects/*.json` |
| 3 | Content catalog | `data/manifests/catalog.json` (generated) |
| 4 | Original documents | `web/public/content/<subject>/originals/` |
| 5 | Generated study guides | `web/public/content/<subject>/study-guides/` |
| 6 | Question datasets | `data/questions/<subject>/` |
| 7 | Exam definitions | `data/exams/<subject>/` |
| 8 | Question generation/validation tools | `scripts/question-processing/` |
| 9 | Exam engine | `src/features/exam-engine/` |
| 10 | Local persistence | `core/database/` (Dexie) + feature repository adapters |
| 11 | Results and review | `src/features/results/` |
| 12 | PDF generation | `scripts/pdf-generation/` (Typst) |

**Question renderer is never coupled to a subject.** It renders `Question` entities generically; subject context comes only from metadata.

---

## 5. Data Flow (Request Lifecycle)

```
Student opens subject
  → subjects/Feature loads subject config from data/subjects/<id>.json
  → sidebar renders Study / Exams / Practice groups from config
  → countdown reads examSchedule.examDate + Africa/Cairo timezone

Student opens Original Material PDF
  → materials/Feature renders EmbedPDF viewer
  → ?page=N deep-link; scroll tracked locally (no analytics)

Student starts an exam
  → exam-engine/Feature: setup screen (exam name, type, count, duration, modes)
  → on Start: create exam session in Dexie with deadline = now + duration
  → render one question at a time (generic Question renderer)
  → Practice mode: check answer → reveal + explanation immediately
  → Exam simulation: no reveal; navigate freely; submit → reveal all

Student finishes
  → results/Feature: snapshot attempt + questions into Dexie (immutable)
  → show summary, timing breakdown, per-question review

Student returns later
  → load stored attempt snapshot from Dexie
  → historical result unchanged even if question bank updates
```

---

## 6. Security Model (Browser-Only, No Backend)

| Control | OWASP Ref | Implementation |
|---|---|---|
| No auth/session | — | No login, no tokens, no cookies for students |
| No remote data exfil | — | No fetch/XHR to student data; all persistence local |
| XSS in question content | A03:2021 | Question text rendered via React (auto-escaping); dangerous HTML only via vetted `react-markdown` + `remark-gfm` allowlist |
| Local storage exposure | A01:2021 | Dexie data is same-origin only; no sensitive PII stored (students are anonymous) |
| PDF safety | — | PDFs served same-origin; EmbedPDF sandboxed; no JS execution in PDFs |
| Content integrity | — | Ingestion scripts validate manifests; corrupted PDFs flagged, not silently ignored |

**Threat model:** The main threat is local data loss (browser clear) and content inaccuracies — mitigated by export/import and content-validation tests, not by server controls.

---

## 7. Deployment Architecture

```
[Static Host / CDN]
    └── out/ (Next.js static export)
        ├── _next/ (JS chunks)
        ├── content/<subject>/originals/*.pdf
        ├── content/<subject>/study-guides/*.pdf
        └── data/<subject>/*.json (catalog + questions + exams)
```

- No server, no database, no build-time secrets required for runtime.
- Build-time: ingestion scripts run locally/CI to convert `content/` (raw uploads) → `data/` (processed datasets) → synced to `public/`.
- Student data never leaves the browser.

---

## 8. Decision Log (ADR)

| ADR | Decision | Status |
|-----|----------|--------|
| ADR-01 | MVVM + content-driven modular monolith | Proposed |
| ADR-02 | Next.js 16 + React 19 + TypeScript, static export | Proposed |
| ADR-03 | Dexie/IndexedDB primary, localStorage preferences only | Proposed |
| ADR-04 | EmbedPDF for PDF viewer | Proposed |
| ADR-05 | Typst for study-guide PDF generation | Proposed |
| ADR-06 | No auth, no backend, no analytics | Proposed (hard requirement) |
| ADR-07 | Per-feature directory structure, <150 lines/file | Proposed |
