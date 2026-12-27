# QB-FCAI-3 — Professor-Based Exam Preparation & Study Platform

A browser-based, static educational platform for university students to prepare for professor-specific examinations.

## Status

**In development — Computer Architecture and Organization (first subject) being built.**

## Architecture

- **Pattern:** MVVM (rich client) + content-driven modular monolith
- **Frontend:** Next.js 16 + React 19 + TypeScript + Tailwind 4 + shadcn/ui
- **Persistence:** Dexie + IndexedDB (local, per-browser; no accounts, no remote sync)
- **PDF viewer:** EmbedPDF (`@embedpdf/react-pdf-viewer`)
- **PDF generation:** Typst
- **Deployment:** Static export, no runtime backend

## Subjects

| Subject | Status |
|---|---|
| Computer Architecture and Organization | In development (first subject) |
| Operating Systems | Reserved — not started until CAO validated |
| Mathematics III | Planned |
| Advanced Software Engineering | Planned |
| Advanced Data Structures | Planned |
| Algorithms | Planned |

## Repository Layout

```
content/          Raw course-material uploads (read-only for the app)
data/             Processed datasets (ingestion output)
docs/             Architecture, design, research, and implementation specs
scripts/          Ingestion, extraction, validation, and sync tooling
web/              Next.js application (App Router, static export)
.agent/           Project-specific agent resources (local-only, gitignored)
.opencode/        OpenCode agents/skills/commands (local-only, gitignored)
```

## License

Application source code is MIT. Course materials in `content/` are **not** part of the app license — see `NOTICE.md`.
