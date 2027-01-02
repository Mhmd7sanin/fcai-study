# FCAI Study — Professor-Based Exam Preparation & Study Platform

> **Credits & inspiration:** FCAI Study was inspired by and modelled on
> [**web-study**](https://github.com/zzokm/web-study) by
> [**Yehia (@zzokm)**](https://github.com/zzokm) — thank you for building the
> reference project this one grew from. All course content served here is from
> FCAI professors' own materials; see the [reference analysis](docs/research/reference-repository-analysis.md).

A browser-based, **static** educational platform for university students to prepare for
professor-specific examinations: the professor's own documents, original visual study
guides, historical papers, seeded mocks and timed practice — with no accounts, no backend
and no tracking. Everything a student does stays in their browser.

## Purpose

FCAI Study exists so students can prepare for a professor's actual exam using
the professor's actual material — untouched past papers, lectures, labs and textbook,
plus original visual study guides written around them — instead of generic summaries.

- **Study from the source:** original files are served exactly as distributed, in an
  embedded viewer; generated study guides are kept clearly separate.
- **Rehearse the real exam:** past papers run as timed simulations with per-question
  timing; seeded mock exams are generated from a blueprint modelled on the professor's
  uploaded finals (see [`docs/content-pipeline/adding-a-subject.md`](docs/content-pipeline/adding-a-subject.md)).
- **Practice without pressure:** untimed chapter/lecture practice with instant checking,
  full model answers and self-assessment for written questions.
- **Private by design:** no accounts, no analytics, no database server. Attempts,
  saved questions and progress live in browser storage (IndexedDB) and can be exported
  as a backup file. The site is a static export, so hosting is cheap and stable.

Content is data-driven: subjects, syllabus, exam formats and questions live under
`data/` + `subjects/` and sync into the web app. To change a subject later, follow
[`docs/content-pipeline/updating-subject-content.md`](docs/content-pipeline/updating-subject-content.md).
Every new or changed source gets a subject-wide impact sweep so relevant
materials, practice questions, guides, exam metadata, routes, tests, and counts
stay in sync; it must not stop at a standalone file listing.

## Status

- **Computer Architecture and Organization** (`coa`, CS331) — **implemented**: original
  materials, 4 visual study guides, 9 historical papers, 5 seeded mocks, 126-question bank,
  practice, simulations, results/review and saved questions.
- **Operating Systems** (`os`, CS341) — **implemented**: original materials (textbook, 7
  lectures, 6 labs, 8 historical papers, schedule, syllabus), 7 visual study guides, 5
  generated mocks, 371-question bank, practice, simulations, results/review and saved
  questions.
- See [`docs/implementation/progress.md`](docs/implementation/progress.md) for the detailed
  state, known limitations and verification steps.

## Architecture

| Area | Choice |
|---|---|
| Pattern | MVVM (rich client) + content-driven modular monolith |
| Framework | Next.js 16.5.3 (App Router, `output: "export"`, `trailingSlash: true`), React 19.2.4, TypeScript 5 |
| Styling | Tailwind CSS 4, project-owned accessible UI kit (`web/src/components/ui/`) |
| Persistence | Dexie 4 / IndexedDB (`qb-prep`) plus local study-time counters, JSON backup export/import |
| PDF viewer | EmbedPDF (`@embedpdf/react-pdf-viewer`), self-hosted `pdfium.wasm` |
| PDF authoring | Typst 0.15.1 (visual study guides and indexed exam companions) |
| Content validation | Zod 4 (`scripts/shared/schema.ts`) |
| Tests | Vitest 4 + Testing Library + fake-indexeddb; Playwright 1.66 against the static export |
| Deployment | Static export (`web/out/`), any static host; no runtime backend |

Full rationale and trade-offs: [`docs/decisions/architecture-decisions.md`](docs/decisions/architecture-decisions.md).

## Features

- **Home** — calm subject grid (CAO and OS both available) with exam date and backup dialog.
- **Subject workspace** — persistent sidebar (desktop) / drawer (mobile) with Cairo-timezone
  exam countdown, Study / Exams / Practice groups, and local backup.
- **Original Materials** — untouched professor files (textbook, 11 lectures, 5 labs, 9 past
  exam scans, schedule, syllabus) in an EmbedPDF viewer with `?page=N` deep links.
- **Study time** — separate per-subject totals span eligible subject routes, while per-PDF
  totals stay specific to each document. Both use the app's visibility and blur/focus event
  behavior, stay on the device, and are cleared by erase-all; they are not attempt timings.
- **Visual Study Guides** — professionally typeset Typst PDFs, one per syllabus chapter,
  kept separate from original materials (same per-PDF study timer applies).
- **Past papers** — midterm and final listings with real dates where printed, duplicate
  handling, exam setup (simulation / practice modes) and attempt history.
- **Mocks** — predefined seeded mocks plus a builder (template, scope, seed) that generates
  deterministic papers from the question bank at runtime. Mock blueprints mirror the
  professor's uploaded finals for the subject (differences are noted in the subject
  syllabus) — see [`docs/content-pipeline/adding-a-subject.md`](docs/content-pipeline/adding-a-subject.md).
- **Practice** — instant MCQ/MSQ/T-F checking and written-question reveal + self-assessment.
- **Exam simulation** — countdown persisted by absolute deadline, pause/resume, per-question
  timing, question palette with flags, auto-submit when time expires.
- **Results & review** — immutable snapshots, score summary, timing stats, filters, sorting,
  essay self-assessment, saved-question toggles and full question review.
- **Saved questions** — bookmark from results or practice, practice a single saved question.
- **Backup & restore** — merge/replace JSON backup and erase-all, validated with Zod.

## Repository Layout

```text
subjects/            Raw course materials, read-only for the app (coa/, os/ placeholder)
data/                Published datasets (subjects, materials, exams, questions, study guides)
scripts/             Ingestion, question validation, content validation, Typst build pipeline
docs/                Research, architecture, design, content pipeline, decisions, implementation
web/                 Next.js static application (src/, e2e/, scripts/, public/)
.agent/, .opencode/  Local-only agent resources (gitignored; never required to build)
```

## Getting Started

Prerequisites: Node.js 22+ (developed on 24), npm. Typst 0.15+ only if you regenerate
study-guide or exam-companion PDFs; Typst is not required for the web build or deployment.

```bash
# 1. Root tooling (content validation, inventory, guide builds)
npm ci
npm run validate:questions     # schema + semantic + coverage rules on the question bank
npm run validate:content       # cross-checks subjects, materials, exams, guides, PDFs

# 2. Web app
cd web
npm ci
npm run dev                    # http://localhost:3000 (syncs content first)
npm run build                  # static export -> web/out/
npm run serve:out              # serve the export on http://127.0.0.1:3100
```

`web` scripts: `dev`, `build`, `lint`, `typecheck`, `test`, `test:e2e`, `sync`,
`copy-pdf-worker`, `serve:out`. `pretest`, `pretypecheck`, `prebuild` and `predev` run the
content sync automatically; `pretest:e2e` builds the export first.

Root scripts: `inventory`, `validate:questions`, `validate:content`, `coverage`,
`build:guides <guide-id>`, `build:exam-companions`, `sync`, `test`.

## Deployment (Docker, like the reference deployment)

The app is a static export (`web/out/`), served in production by nginx in a container —
the same pattern as the reference deployment this project is modelled on. This is the
stable, recommended way to run it:

```bash
# On the server (needs Docker with the Compose plugin):
git clone https://github.com/Mhmd7sanin/fcai-study.git
cd fcai-study
docker compose up -d --build        # builds the image and starts fcai-study
docker compose ps                    # container should be (healthy)
curl http://localhost:8080/          # host port 8080 -> container 3000 (APP_PORT to change)
```

How it works:

1. **`Dockerfile`** (3 stages): install web dependencies → build the static export
   (content sync runs as part of `prebuild`) → copy `web/out/` into an
   `nginx:1.27-alpine` image. No Node runtime in production.
2. **`docker/nginx.conf`**: gzip, immutable caching for hashed `/_next/static/` assets,
   correct `application/wasm` MIME for the EmbedPDF engine (`/pdfium.wasm`), PDF caching
   under `/content/`, and `absolute_redirect off` so HTTPS works behind a proxy.
3. **`docker-compose.yml`**: one service (`fcai-study`), `restart: unless-stopped`,
   host port from `APP_PORT` (default `8080`).

Day-to-day operations:

```bash
docker compose logs -f fcai-study         # logs
docker compose restart fcai-study          # restart
git pull && docker compose up -d --build   # update to the latest code
docker compose down                     # stop (static site: no data to lose)
```

For a public domain, put a reverse proxy (Caddy, Nginx Proxy Manager, Dokploy, …) in
front of port 8080 terminating HTTPS and pointing at the container — the app itself
needs no environment variables, database, or secrets. Without Docker, any static host
works too: run `npm run build` in `web/` and serve the resulting `web/out/` directory.

## Testing

| Check | Command | Scope |
|---|---|---|
| Question bank validation | `npm run validate:questions` (root) | 126 questions, coverage, templates, exams |
| Content validation | `npm run validate:content` (root) | all datasets, files, PDF page counts, companion manifest freshness |
| Lint | `npm run lint` (web) | ESLint, zero warnings |
| Typecheck | `npm run typecheck` (web) | `tsc --noEmit` |
| Unit / integration | `npm test` (web) | 50 Vitest tests (grading, sessions, mocks, DB, content, question UI, markdown diagrams) |
| End-to-end | `npm run test:e2e` (web) | 4 Playwright specs against the static export |

CI (`.github/workflows/ci.yml`) runs content validation, then lint, typecheck, unit tests,
static build and Playwright E2E. See [`docs/implementation/testing-strategy.md`](docs/implementation/testing-strategy.md).

## Content Pipeline

```text
subjects/coa/  (raw, never edited by the app)
   │  scripts/ingestion/inventory.ts           -> data/manifests/inventory-coa.json
   │  manual/agent extraction + transcription  -> data/extraction/coa/*.md
    │  data/questions/coa/parts/*.json          -> assembled bank.json + coverage-matrix.json
    │  scripts/study-guide-generation/typst/*.typ + lib/guide.typ
    │       └─ scripts/pdf-generation/typst-pipeline.ts -> data/study-guides/coa/pdfs/*.pdf
    │  data/exams/<subject>/index.json + data/questions/<subject>/bank.json
    │       └─ npm run build:exam-companions -> data/exam-companions/<subject>/pdfs/*.pdf
    ▼
data/  (published datasets, validated by Zod)
   │  web/scripts/sync-content.mjs
   ▼
web/src/content/ + web/public/content/ (generated, gitignored)
```

Details: [`docs/content-pipeline/ingestion-process.md`](docs/content-pipeline/ingestion-process.md),
[`question-generation.md`](docs/content-pipeline/question-generation.md),
[`study-guide-generation.md`](docs/content-pipeline/study-guide-generation.md),
[`exam-companion-pdfs.md`](docs/content-pipeline/exam-companion-pdfs.md),
[`validation-rules.md`](docs/content-pipeline/validation-rules.md).

The exam-companion command creates a PDF for every indexed historical exam and fixed seeded
mock in every available subject; arbitrary browser-created mocks are not static artifacts.
Run it before content validation and sync after changing an exam, its canonical answers,
bank version, or mock-selection inputs. The linked workflow documents provenance, supported diagrams,
layout checks, stale-manifest handling, and publication.

## Adding a Subject

A subject is **configuration + datasets only** — no new pages or subject-specific logic:

1. `data/subjects/<id>.subject.json` (status, chapters, lectures, exam schedule, icon/accent).
2. `data/materials/<id>/index.json`, `data/exams/<id>/index.json`,
   `data/study-guides/<id>/index.json`, `data/questions/<id>/bank.json` + parts.
3. Run `npm run build:exam-companions`, `npm run validate:questions`,
   `npm run validate:content` and `npm run sync`. The shared pipeline discovers all
   available subjects; see the [exam-companion workflow](docs/content-pipeline/exam-companion-pdfs.md).

## Documentation

| Area | Documents |
|---|---|
| Research | [`reference-repository-analysis.md`](docs/research/reference-repository-analysis.md), [`technology-evaluation.md`](docs/research/technology-evaluation.md), [`design-research.md`](docs/research/design-research.md) |
| Architecture | [`system-architecture.md`](docs/architecture/system-architecture.md), [`folder-structure.md`](docs/architecture/folder-structure.md), [`data-model.md`](docs/architecture/data-model.md), [`content-schema.md`](docs/architecture/content-schema.md), [`persistence-design.md`](docs/architecture/persistence-design.md) |
| Design | [`design-system.md`](docs/design/design-system.md), [`navigation.md`](docs/design/navigation.md), [`screen-specifications.md`](docs/design/screen-specifications.md) |
| Content pipeline | [`ingestion-process.md`](docs/content-pipeline/ingestion-process.md), [`question-generation.md`](docs/content-pipeline/question-generation.md), [`study-guide-generation.md`](docs/content-pipeline/study-guide-generation.md), [`exam-companion-pdfs.md`](docs/content-pipeline/exam-companion-pdfs.md), [`validation-rules.md`](docs/content-pipeline/validation-rules.md) |
| Decisions | [`architecture-decisions.md`](docs/decisions/architecture-decisions.md) |
| Implementation | [`roadmap.md`](docs/implementation/roadmap.md), [`testing-strategy.md`](docs/implementation/testing-strategy.md), [`progress.md`](docs/implementation/progress.md), [`risk-register.md`](docs/implementation/risk-register.md) |
| Visualizers | [`docs/visualizers/`](docs/visualizers/README.md) — interactive step-player engine (`web/src/features/visualizers/`, subjects/<subject>/<visualizer>/): OS CPU scheduling (with Lab-4 context-switch cost), CAO cache mapping and pipeline/hazards implemented + tested; architecture, stack decision and remaining chapter maps in the linked docs |

`summary.md` at the repository root preserves the original Phase 0 architecture plan; where
it differs from the shipped code, the documents above and the ADR log are authoritative.

## Local Agent Resources

`.agent/` and `.opencode/` (`agents/`, `skills/`, `commands/`) hold optional project-local
agent notes and OpenCode helpers. Both directories are **gitignored**. Nothing in them is
required to build, test or understand the repository, and no manual agent setup is required —
recreate them from the docs if you want local helpers.

## Privacy

No accounts, no analytics, no network calls for student data. Progress lives in IndexedDB in
the student's browser; exporting a backup is the only way data leaves the device, and only
when the student downloads it.

## License

Application source (`web/`), tooling (`scripts/`) and documentation (`docs/`) are MIT. Raw
course materials under `subjects/` and derived study content are **not** MIT-licensed — see
[`NOTICE.md`](NOTICE.md).
