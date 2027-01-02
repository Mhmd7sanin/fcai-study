# System Architecture

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Pattern:** MVVM (rich client) + content-driven modular monolith, static export
**Date:** 2026-12-29
**Status:** Implemented (decisions in `docs/decisions/architecture-decisions.md`)

---

## 1. Decision Summary

| Factor | Decision | Reason |
|---|---|---|
| Delivery | Pure static export (`next build` → `web/out/`), no server runtime | No accounts, no backend; deployable to any static host |
| UI | MVVM-style rich client: feature components + hooks + pure logic in `src/lib` | Exam engine needs client timers, Dexie persistence, pause/resume, seeded generation |
| Structure | Content-driven modular monolith organised by **feature** (not layer) | One feature = one directory with its UI, logic usage and tests |
| Extensibility | Subjects are data (`data/subjects/*.subject.json` + datasets), never code | Adding OS or future subjects requires no new pages |
| Persistence | Dexie/IndexedDB `qb-prep` with versioned migrations + JSON backup | Survives refresh, supports migrations, export/import, no remote DB |
| Content | Build-time datasets synced into `web/src/content` (typed registry) and `web/public/content` (files) | No runtime API; content validation happens before build |

**Why not a server-app / MVC / Clean Architecture:** there is no server and no request
pipeline; the domain is small and stable; a separate controller/service/repository layer per
feature would be ceremony without benefit. **Why not microservices:** no backend, single
deployment artefact.

---

## 2. Runtime Architecture

```text
Browser (static files from any host)
┌──────────────────────────────────────────────────────────────────────┐
│ Next.js static export (web/out/)                                     │
│  app/ routes ──► feature components (client islands where needed)   │
│     │                    │                                            │
│     │                    ├─ src/lib/*   pure logic (grading, mocks,  │
│     │                    │              session, clock, backup, …)   │
│     │                    └─ Dexie ──► IndexedDB "qb-prep"            │
│     │                                                                │
│     └─ src/content/*.json  (bundled at build time by sync-content)   │
│  public/content/<subject>/... (originals, guide and exam PDFs)       │
│  public/pdfium.wasm (EmbedPDF engine, self-hosted)                  │
└──────────────────────────────────────────────────────────────────────┘
        ▲ built by
┌───────┴──────────────────────────────────────────────────────────────┐
│ Repo pipeline (Node): sync-content.mjs, copy-pdf-worker.mjs,         │
│ scripts/* validation, Typst guide/exam PDF compilation, data/        │
└──────────────────────────────────────────────────────────────────────┘
```

No analytics, no external fonts, no CDN requests, no third-party runtime calls.

---

## 3. Source Organisation (`web/src`)

| Area | Path | Responsibility |
|---|---|---|
| Routes | `app/` | Prerendered pages, metadata, `generateStaticParams`, Suspense wrappers for `/take` and `/results` |
| Features | `features/<name>/` | UI + local state for one slice: `home`, `shell`, `workspace`, `materials`, `guides`, `viewer`, `exams`, `mocks`, `practice`, `engine`, `results`, `saved`, `portability` |
| Domain / logic | `lib/` | `types`, `content`, `records`, `db`, `session`, `session-clock`, `session-result`, `grade`, `mocks`, `seed`, `attempts`, `backup`, `question-utils`, `hooks`, `route-params`, `utils` |
| UI kit | `components/ui/` | Accessible primitives (`Button`, `Badge`, `Dialog`, `Field`/inputs, `PageHeader`, `LoadingBlock`, `ErrorState`, `EmptyState`, `Markdown`) |
| Generated content | `content/` | Gitignored registry written by `scripts/sync-content.mjs` (`subjects.json`, `<id>/*.json`, `index.ts`) |
| Tests | `tests/` | Vitest setup + 6 unit/integration suites |

### Feature modules

| Feature | Key files | Notes |
|---|---|---|
| `home` | `subject-card.tsx` | Subject grid cards |
| `shell` | `subject-shell.tsx`, `sidebar-content.tsx`, `sidebar-nav.tsx`, `countdown.tsx`, `subject-icon.tsx` | Layout, drawer, navigation, Cairo countdown |
| `workspace` | `workspace-overview.tsx`, `coming-soon-workspace.tsx` (future subjects only), `chapter-index.tsx`, `activity-lists.tsx` | Subject landing |
| `materials` | `materials-index.tsx`, `material-viewer.tsx` | Original materials |
| `guides` | `guides-index.tsx`, `guide-viewer.tsx` | Visual study guides |
| `viewer` | `pdf-viewer.tsx` | EmbedPDF dynamic wrapper |
| `exams` | `exam-list.tsx`, `exam-setup.tsx`, `exam-setup-parts.tsx` | Lists, setup, history |
| `mocks` | `mocks-page.tsx`, `mock-builder.tsx`, `generated-list.tsx` | Predefined + builder + saved papers |
| `practice` | `practice-hub.tsx`, `practice-scope.tsx` | Scope selection |
| `engine` | `take-route.tsx`, `take-session.tsx`, `question-card.tsx`, `option-list.tsx`, `essay-response.tsx`, `question-palette.tsx`, `use-start-session.ts` | Attempt engine |
| `results` | `results-route.tsx`, `results-view.tsx`, `question-review.tsx` | Summary + review |
| `saved` | `saved-list.tsx` | Bookmarks |
| `portability` | `backup-dialog.tsx` | Export / import / erase |

### Deviation from the initial per-feature layer contract

The Phase 0 template proposed `api/`, `domain/`, `persistence/`, `validation/`, `ui/` folders
inside each feature. With no server, there are no HTTP controllers, and shared logic is
small enough to live in `src/lib/*` (pure, directly unit-tested) rather than duplicated
per-feature. The invariants kept: every feature owns one directory, UI never talks to Dexie
directly except through `lib/attempts.ts` / `lib/db.ts` helpers, and pure functions are
tested without DOM. Several large components exceed the 150-line guideline (noted in
`docs/implementation/progress.md`).

---

## 4. Subject-Extensibility Model

A subject is a config file plus four dataset files:

```text
data/
├── subjects/<id>.subject.json          # identity, schedule, chapters, lectures, labs
├── materials/<id>/index.json           # original files catalog (+ sourceFile, text)
├── exams/<id>/index.json               # exams, mockTemplates
├── study-guides/<id>/index.json        # guide metadata → pdfUrl
├── exam-companions/<subject>/pdfs/     # generated indexed-exam companion PDFs
└── questions/<id>/
    ├── bank.json                       # { subjectId, version, generatedAt, questions[] }
    ├── parts/*.json                    # authored parts (source of bank.json)
    └── coverage-matrix.json            # generated by `npm run coverage`
```

`web/scripts/sync-content.mjs` copies these into `src/content/` (rewriting paths as
needed), copies raw subject files to `public/content/<id>/originals/`, guide PDFs to
`public/content/<id>/study-guides/`, and exam companion PDFs to
`public/content/<id>/exam-companions/`. It writes `src/content/index.ts` with typed getters:
`getSubjects()`, `getSubject(id)`, `getMaterialsIndex(id)`, `getExamsIndex(id)`,
`getGuidesIndex(id)`, `getBank(id)`.

Exam companions are generated from each available subject's indexed historical exams and
fixed seeded mocks. Their artifact convention is
`data/exam-companions/<subject>/pdfs/<exam-id>.pdf`, published at
`/content/<subject>/exam-companions/<exam-id>.pdf`. The shared root command
`npm run build:exam-companions` resolves historical question IDs in index order and fixed
mocks with the app's deterministic selection logic. Browser-created mocks are user-local,
not indexed, and have no static companion. A generated manifest fingerprints the inputs;
`npm run validate:content` rejects missing or stale artifacts. See the
[exam companion authoring workflow](../content-pipeline/exam-companion-pdfs.md) for
provenance and document-quality rules.

Example keys in `data/subjects/coa.subject.json`:

```json
{
  "id": "coa", "status": "available", "order": 1,
  "name": "Computer Architecture and Organization", "shortName": "CAO",
  "courseCode": "CS331", "icon": "cpu", "accent": "navy",
  "organizationType": "lecture", "semester": "Fall 2026/2027",
  "examSchedule": {
    "examDate": "2027-01-05T09:00:00+02:00",
    "examEnd": "2027-01-05T11:00:00+02:00",
    "timezone": "Africa/Cairo", "label": "Final exam · CS331",
    "slot": "9:00 – 11:00",
    "source": "Final Exams Schedule General Programs - Fall 2026-2027 - V1.pdf"
  },
  "chapters": [{ "id": "ch1", "number": 1, "title": "…", "range": "1.1–1.13", "sections": [] }],
  "lectures": [{ "id": "lec-01", "title": "…", "chapterId": "ch1" }],
  "labs": [{ "id": "lab-1", "title": "…" }],
  "questionBankVersion": 2
}
```

No page, route or component references a subject id; `coa` and `os` are both rendered by
`app/subjects/[id]/…` from the registry.

---

## 5. Core Runtime Flows

### Start an attempt

```
Exam setup / Practice scope / Mock builder / Saved list
  → useStartSession() → createSession(...)               [lib/session.ts]
  → db.sessions.put(session)                              [lib/db.ts]
  → router.push(`/take/?session=${session.id}`)
```

- Simulation: `durationMinutes` + `deadlineAt = now + duration`.
- Practice: no deadline; elapsed timer only.

### Answer & autosave (`/take`)

```
take-route loads session from Dexie, rehydrates open timing segments, redirects if completed
  → take-session renders current question (question-card / option-list / essay-response)
  → answers mutate local session state; debounced 300ms persist via db.sessions.put
  → pagehide / visibilitychange flush; pause flushes and sets pausedAt
  → every tick: if simulation and now >= deadlineAt → auto-submit
```

### Submit & results

```
completeSession(session, bankVersion)                     [lib/session-result.ts / lib/session.ts]
  → grades objective answers, computes timing & score    [lib/grade.ts]
  → saves ResultRecord snapshot (questions + answers)     [lib/attempts.ts]
  → marks session completed with resultId, updates progress once
  → router.replace(`/results/?resultId=${result.id}`)
Results page reads only the stored snapshot; essay self-assessment updates the snapshot in
place (partial = half marks).
```

### Backup

```
BackupDialog → buildBackup() (Zod-validated format qb-student-backup v1)
  → download JSON; import (merge/replace) → restore via Zod schema; erase-all clears tables
```

---

## 6. Security & Privacy Model (no backend)

| Control | OWASP ref | Implementation |
|---|---|---|
| No auth surface | — | No login, tokens, cookies, or accounts; nothing to bypass |
| No remote exfiltration | — | Zero analytics/trackers; no network calls carrying student data |
| XSS in content | A03 | React escapes everything; Markdown via `react-markdown` + `remark-gfm` with raw HTML disabled |
| Local data exposure | A01 | Student data stays in same-origin IndexedDB; no PII collected |
| Backup import safety | A08 | `lib/backup.ts` validates format, version and shape with Zod before writing |
| PDF handling | — | EmbedPDF + self-hosted `pdfium.wasm`; PDFs are same-origin static files; no external viewer |
| Content integrity | — | Zod validation + semantic rules in CI (`validate:questions`, `validate:content`); invalid content fails the build |
| Dependency risk | A06 | Dependencies pruned to a minimal set; `npm audit` clean at release (Next.js upgraded to 16.5.3 for advisories) |

**Threat model:** the realistic threats are local data loss (browser data cleared) and
content errors. Mitigations are export/import, immutable result snapshots and automated
content validation — not server controls. See `docs/implementation/risk-register.md`.

---

## 7. Deployment

```text
web/out/
├── index.html, 404.html
├── subjects/coa/<route>/index.html        # 70+ prerendered pages
├── take/index.html, results/index.html    # client-rendered shells
├── _next/static/...                       # JS/CSS chunks
├── content/coa/originals/...              # original PDFs, JPG scans
├── content/coa/study-guides/*.pdf         # 4 guide PDFs
├── content/<subject>/exam-companions/*.pdf # indexed historical and fixed-mock companions
└── pdfium.wasm
```

- Build: `cd web && npm run build` (runs `copy-pdf-worker` + `sync-content` first). The
  `web/scripts/serve-out.mjs` helper serves `out/` locally on `127.0.0.1:3100` for E2E and
  manual checks of the exported build.
- Any static host works (GitHub Pages, Netlify, S3/CDN, Nginx). `trailingSlash: true` makes
  directory-index resolution predictable.
- Typst is an authoring-time prerequisite for `npm run build:guides` and
  `npm run build:exam-companions`, not a web-build or deployment dependency. Generated PDFs
  are validated and synced as static files; deployment does not compile them.
- No runtime environment variables, secrets or server code.

---

## 8. Decision Log

Full ADR list with alternatives and consequences: `docs/decisions/architecture-decisions.md`
(ADR-01 MVVM/monolith, ADR-02 Next static export, ADR-03 Dexie, ADR-04 EmbedPDF, ADR-05
Typst, ADR-06 no backend/analytics, ADR-07 content-driven subjects, ADR-08 custom UI kit,
ADR-09 seeded mock generation, ADR-10 static server for E2E, ADR-11 question schema and
coverage, ADR-12 trailing-slash export). All are **Accepted**.
