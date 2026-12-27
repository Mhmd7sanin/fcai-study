# Folder Structure

**Project:** Professor-Based Exam Preparation & Study Platform  
**Date:** 2026-12-27  
**Status:** Proposed

---

## Root Layout

```
project-root/
├── content/                         # RAW uploads — project owner uploads here. NEVER edited by app.
│   ├── computer-architecture/
│   │   ├── books/
│   │   ├── lectures/
│   │   ├── labs/
│   │   ├── past-exams/
│   │   ├── exam-schedule/
│   │   └── references/
│   │
│   └── operating-systems/           # RESERVED — not touched until CAO validated
│       ├── books/
│       ├── lectures/
│       ├── labs/
│       ├── past-exams/
│       ├── exam-schedule/
│       └── references/
│
├── data/                            # PROCESSED datasets (output of ingestion). Synced to public/.
│   ├── subjects/
│   │   └── computer-architecture.subject.json
│   ├── questions/
│   │   └── computer-architecture/
│   │       ├── bank.json
│   │       └── coverage-matrix.json
│   ├── exams/
│   │   └── computer-architecture/
│   │       ├── midterm-2026.json
│   │       └── final-2025.json
│   ├── study-guides/
│   │   └── computer-architecture/
│   │       └── index.json
│   ├── manifests/
│   │   └── catalog.json             # Generated runtime content index
│   └── generated/                   # Build-time generator output
│
├── scripts/                         # Ingestion, extraction, generation, validation
│   ├── ingestion/
│   │   ├── inventory.ts
│   │   └── extract-text.ts
│   ├── extraction/
│   │   ├── ocr.ts
│   │   └── diagram-detect.ts
│   ├── question-processing/
│   │   ├── extract-questions.ts
│   │   ├── validate.ts
│   │   └── coverage.ts
│   ├── study-guide-generation/
│   │   └── build-guide.ts
│   ├── pdf-generation/
│   │   └── typst-pipeline.ts
│   ├── validation/
│   │   └── content-integrity.ts
│   └── synchronization/
│       └── sync-to-public.ts        # data/ → web/public/ (like reference sync-content.mjs)
│
├── docs/
│   ├── research/
│   │   ├── reference-repository-analysis.md
│   │   ├── technology-evaluation.md
│   │   └── design-research.md
│   ├── architecture/
│   │   ├── system-architecture.md
│   │   ├── folder-structure.md
│   │   ├── data-model.md
│   │   ├── content-schema.md
│   │   └── persistence-design.md
│   ├── design/
│   │   ├── design-system.md
│   │   ├── navigation.md
│   │   └── screen-specifications.md
│   ├── content-pipeline/
│   │   ├── ingestion-process.md
│   │   ├── question-generation.md
│   │   ├── study-guide-generation.md
│   │   └── validation-rules.md
│   ├── decisions/
│   │   └── architecture-decisions.md
│   └── implementation/
│       ├── roadmap.md
│       ├── testing-strategy.md
│       └── progress.md
│
├── web/                             # Next.js application
│   ├── src/
│   │   ├── app/                     # App Router routes
│   │   │   ├── layout.tsx
│   │   │   ├── page.tsx             # Home: subject selection
│   │   │   ├── subjects/[id]/       # Subject workspace (shell)
│   │   │   │   ├── page.tsx
│   │   │   │   ├── materials/
│   │   │   │   ├── study-guides/
│   │   │   │   ├── exams/
│   │   │   │   ├── practice/
│   │   │   │   ├── exam/[id]/       # Exam setup
│   │   │   │   ├── take/[id]/       # Exam session (practice/simulation)
│   │   │   │   └── results/[id]/    # Exam results
│   │   │   └── globals.css
│   │   │
│   │   ├── features/                # Vertical-slice features (see contract)
│   │   │   ├── subjects/
│   │   │   ├── sidebar/
│   │   │   ├── materials/
│   │   │   ├── study-guides/
│   │   │   ├── exams/
│   │   │   ├── practice/
│   │   │   ├── exam-engine/
│   │   │   ├── results/
│   │   │   ├── saved/
│   │   │   └── generated-exams/
│   │   │
│   │   ├── shared/
│   │   │   ├── kernel/
│   │   │   ├── middleware/
│   │   │   └── lib/
│   │   │
│   │   ├── core/
│   │   │   ├── database/            # Dexie schema + migrations
│   │   │   ├── config/              # Subject registry + app config
│   │   │   └── cache/
│   │   │
│   │   ├── lib/                     # Thin cross-cutting (date utils, cn, etc.)
│   │   ├── hooks/                   # Shared React hooks
│   │   ├── types/                   # Global TS types
│   │   └── tests/                   # Test helpers + setup
│   │
│   ├── public/
│   │   ├── content/                 # Synced from content/ → processed PDFs
│   │   │   ├── computer-architecture/
│   │   │   │   ├── originals/       # Original professor materials (PDFs)
│   │   │   │   └── study-guides/    # Generated study-guide PDFs
│   │   │   └── operating-systems/   # reserved
│   │   │
│   │   ├── data/                    # Synced from data/ (JSON manifests)
│   │   │
│   │   ├── pdf.worker.min.mjs
│   │   ├── pdfium.wasm
│   │   └── favicon.ico
│   │
│   ├── scripts/                     # sync, build-id, pdf-worker copy
│   ├── next.config.ts
│   ├── package.json
│   ├── tsconfig.json
│   └── vitest.config.ts
│
│   └── tests/                       # Playwright E2E
│
├── .agent/                          # Project-specific agent resources (local-only)
├── .opencode/                       # OpenCode local agents/skills/commands (local-only)
│   ├── agents/
│   ├── skills/
│   └── commands/
│
├── .gitignore
├── README.md
└── NOTICE.md                        # Third-party course-materials notice
```

---

## .gitignore Rules

```gitignore
# Local-only agent resources
.agent/
.opencode/

# Node
node_modules/
.next/
out/
*.log
npm-debug.log*

# Build outputs
web/out/
web/.next/

# OS
.DS_Store
Thumbs.db

# Temporary extraction / working files (non-distributable)
scripts/**/tmp*/
*.tmp
**/ocr-workdir/

# NOT ignored (essential, distributable):
# content/         <- raw course materials (tracked if shareable; otherwise documented)
# data/            <- processed datasets (tracked)
# web/public/content/ <- synced PDFs (tracked or built)
# docs/            <- documentation (tracked)
```

> Note: `content/` raw course materials may be large binary PDFs. Decide with the owner whether to track them in Git or LFS. The repository must remain buildable without them; ingestion scripts document how to process them.

---

## Per-Feature File Contract

Every feature under `src/features/<name>/` must contain (minimum):

```
<name>.types.ts
<name>.api.ts
validation/<name>.Validator.ts
domain/<name>Service.ts
persistence/<name>Repository.ts
persistence/<name>RepositoryImpl.ts
api/<name>Controller.ts
ui/use<Name>ViewModel.ts
ui/<Name>Page.tsx
ui/components/
__tests__/
```

Every file ≤ 150 lines. Every feature has unit + integration + E2E coverage.
