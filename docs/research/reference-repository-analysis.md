# Reference Repository Analysis — `zzokm/web-study`

**Source inspected:** `subjects/_ref_web-study/` (full clone of https://github.com/zzokm/web-study)  
**Live app:** https://webtech.yehia.dev/  
**Analysis date:** 2026-12-27 (adaptation notes refreshed 2026-12-29 to match the shipped app)  
**Scope:** Complete source tree (data/, scripts/, docs/, web/) — not screenshots or README only.

> Everything in sections 1–8 describes the **reference repository** as it was inspected. Where
> this project's adaptation differs, the final decision is stated in the "Our decision" /
> "Our adaptation" notes and in `docs/decisions/architecture-decisions.md`.

---

## 1. Actual Application Architecture

The app is a **static, content-driven Next.js 16 App Router** site exported via `next build --webpack` (static export → `out/`). There is **no runtime backend**. All content (exams, lectures, questions, manifests) lives as static JSON + PDFs under `data/` and is synced into `web/public/` before build/deploy.

Key architectural characteristics:
- **Content-driven:** Adding a new subject/year = add JSON + PDFs + regenerate catalog. No new page code per subject.
- **Single-subject scope:** The reference app covers ONE subject (Web Technology). It does NOT have a subject-selection home page or multi-subject routing. This is a gap our platform must fill.
- **Browser-only persistence:** Student progress, answers, results, bookmarks, and mock-exam specs live in `localStorage` (key-prefixed `webstudy:*:v1`). No IndexedDB, no accounts, no sync.
- **Client-rendered exam engine:** Practice session is one big client component (`practice-session.tsx`, ~927 lines) handling selection, checking, navigation, timing, pause/resume, results persistence, and finish.
- **PDF viewing via EmbedPDF:** `@embedpdf/react-pdf-viewer` + pdf.js worker (`pdfium.wasm`, `pdf.worker.min.mjs`) for original exam/lecture PDFs. Tabbed multi-document viewer, `?page=N` deep-linking, scroll tracking.

Source locations:
- Routes: `web/src/app/` (App Router)
- Domain lib: `web/src/lib/` (exam-start, practice-*, mock-exam, pdf-assets, questions, saved-questions)
- UI: `web/src/components/` (pdf/, practice/, questions/, ui/ [shadcn])
- Types: `web/src/types/question.ts`
- Static export config: `web/next.config.ts`

---

## 2. Existing Technology Stack

| Layer | Choice | Version | Notes |
|---|---|---|---|
| Framework | Next.js | 16.2.7 | App Router, static export (`--webpack`) |
| React | React | 19.2.4 | Client + server components |
| Styling | Tailwind CSS | 4 | `@tailwindcss/postcss` |
| UI primitives | shadcn/ui | `shadcn` ^4.10.0 | Radix-based (`@base-ui/react` ^1.5.0, `vaul`, `sonner`) |
| Icons | lucide-react | ^1.17.0 | |
| PDF viewer | EmbedPDF (`@embedpdf/react-pdf-viewer`) | ^2.14.3 | + `pdfjs-dist` 4.8.69, `react-pdf` 9.2.1 |
| Charts | Recharts | ^3.8.0 | Analysis dashboard only |
| Code highlight | Shiki | ^4.2.0 | Exam/code blocks |
| State persistence | localStorage | — | Custom key-prefixed wrappers (no Dexie) |
| Schema validation | Zod | ^4.4.3 | Used lightly |
| Dates | date-fns | ^4.4.0 | |
| Testing | Vitest | ^4.1.8 | Unit + lib tests |
| Lint | ESLint | ^9 | `eslint-config-next` |
| Build | Static export | `out/` | Docker on port 7821 or static host |

Package deps of note (from `web/package.json`): `@embedpdf/react-pdf-viewer`, `zod`, `shiki`, `recharts`, `next-themes`, `cmdk`, `embla-carousel-react`, `react-markdown`, `remark-gfm`, `input-otp`, `react-day-picker`, `react-resizable-panels`, `tw-animate-css`, `class-variance-authority`, `clsx`, `tailwind-merge`.

Missing vs. our requirements: **Dexie/IndexedDB** (reference uses localStorage only — we upgraded to IndexedDB), **typst** (not present — adopted for study-guide PDF generation), **multi-subject data model** (reference is single-subject). Animation libraries were evaluated and deliberately **not** added: two CSS transitions cover the only motion in the app (ADR-08).

---

## 3. Folder Structure

```
web-study/
├── data/                          # Source-of-truth content (synced to public/)
│   ├── exams/                     # exam JSON per year (2021, 2024, 2025)
│   │   └── originals/             # original exam PDFs + .txt extractions
│   ├── explanations/              # per-domain explanation JSONs
│   ├── lectures/                  # lecture PDFs (frontend/, backend/, references/)
│   ├── manifests/                 # exams.json, lectures.json, questions, code-examples
│   ├── written-questions/         # written Qs + AI review prompt
│   └── allocations/               # topic allocation maps per year
├── scripts/                       # Python tooling (audit, sync, normalize, build explanations)
├── web/                           # Next.js app
│   ├── public/                    # synced content + PDF worker/wasm
│   ├── src/
│   │   ├── app/                   # App Router routes
│   │   ├── components/            # pdf/, practice/, questions/, ui/, layout/, feedback/, report/
│   │   ├── lib/                   # exam-start, practice-*, mock-exam, pdf-assets, questions, analytics
│   │   ├── hooks/                 # use-mobile, use-practice-keyboard, use-practice-session-status
│   │   └── types/                 # question.ts (Question, ExamMeta, Catalog, MockExamSpec, …)
│   ├── scripts/                   # sync-content.mjs, copy-pdf-worker, write-build-id, audit-ci
│   ├── next.config.ts
│   ├── package.json
│   └── vitest.config.ts
├── docs/
│   ├── FEATURES.md                # full feature reference (authoritative)
│   ├── GA4_EVENTS_GUIDE.md
│   └── GA4_SETUP.md
├── LICENSE (MIT — app code only)
├── NOTICE.md (course materials NOT MIT)
├── README.md
└── docker-compose.yml / Dockerfile / docker/nginx.conf
```

---

## 4. Question and Exam Data Models

### Question type (`web/src/types/question.ts`)
```ts
type QuestionType = "true_false" | "mcq" | "written" | "other";
interface Question {
  id: string;                     // stable within exam file
  topic: string;
  questionText: string;
  context: QuestionContext | null;       // text/code/codeLanguage
  questionSegments: QuestionContentSegment[];  // text | code segments
  options: QuestionOption[];             // id, type, content, codeLanguage
  correctAnswerId: string;
  explanation: string;
  questionKey: string;                   // globally unique dedup key
  origin: string;
  sourceFile: string;
  sourceQuestionId: string;
  questionType: QuestionType;
  lectureSlug: string;
  examOrder: number;
  relatedTopics?: string[];              // lecture IDs (topic allocation)
  expectedAnswer?: string | null;        // written model answer
  writtenRubric?: WrittenRubric | null;  // outcome-based grading checks
  answerLanguage?: string | null;
  appearances?: Array<{origin, sourceFile, sourceQuestionId}>;
  origins?: string[];
  repetitionGroupRank?: number;
}
```

### Exam file (`data/exams/<year>.json`)
Array of blocks. Each block: `{ id, topic, context, questions: [Question] }`.

### Exam manifest (`data/manifests/exams.json`)
```ts
{ exams: { [year]: { year, title, examFile, pdfPath, pageCount } } }
```

### Catalog (`Catalog` interface)
Aggregated runtime index: `examYears`, `tracks`, `lectureMeta`, `examMeta`, `questions`, `byExamYear`, `byLectureSlug`, `repetitiveKeys`, `questionByKey`. Regenerated on `sync`.

---

## 5. PDF Viewer Implementation

**Library:** `@embedpdf/react-pdf-viewer` (EmbedPDF) wrapping pdf.js. Worker + wasm served from `public/` (`pdf.worker.min.mjs`, `pdfium.wasm`, `pdf.worker.version.txt`). Copied via `scripts/copy-pdf-worker.mjs` (runs on `postinstall`, `predev`, `prebuild`).

**Viewer component:** `web/src/components/pdf/lecture-viewer-full.tsx`
- `PDFViewer` with `config = { wasmUrl, theme: 'dark', tabBar: 'always', disabledCategories, documentManager: { initialDocuments } }`
- Multi-document tabs (lectures or exams share one viewer).
- `onReady` → activate document + scroll to page (`?page=N` deep-link).
- Scroll plugin `onLayoutReady` → track page view analytics (debounced 300ms).
- Document-manager `onActiveDocumentChanged` → route sync + analytics.
- `customizeLectureViewerUi(registry)` for UI customization.
- Height: `min(80vh, 900px)`.

**Page-specific navigation:** URL `?page=N` read on mount; viewer scroll updates tracking (not URL, per implementation).

**Source file demonstrating it:** `web/src/components/pdf/lecture-viewer.tsx` (wrapper) + `lecture-viewer-full.tsx` (EmbedPDF core) + `lecture-pdf-config.ts` (disabled categories/UI).

---

## 6. Exam Session Lifecycle

### Setup / Start
- `practice-setup.tsx`: setup screen per entry point (exam, lecture, written, repetitive, saved, mock). Controls: shuffle questions, shuffle MCQ options, show timer, exam simulation, include written, written track.
- Config encoded into storage-key suffix via `configStorageSuffix()` (`:s00000[:wf|wb|be]`).
- Mock exam: `mock-exam-setup.tsx` with question-count slider, FE/BE share, seed, regenerate, resume/start-fresh.

### Session
- `practice-session.tsx`: one-question-at-a-time card. Progress bar, index, check answer, prev/next, save, report issue, pause overlay, floating timer, keyboard shortcuts (arrows/Enter/Space/S).
- Timing: `shownAt`/`checkedAt`/`thinkingMs` per attempt; pause adjusts `shownAt`.
- Exam simulation: no reveal until submit; `patchQuestionThinkingFrozen` on Next; `patchAllQuestionsRevealed` on submit.

### Persistence (per session key in localStorage)
- `webstudy:practice-v1:<scope>:<sessionKey>` — progress (QuestionAttempt map).
- `webstudy:practice-display-v1:<scope>:<sessionKey>` — display snapshot (question order + option order).
- `webstudy:practice-active-v1` — active session (returnPath, sessionKey, canonicalKey, config, currentIndex, updatedAt).
- `websthey:practice-session-pointer` — in-progress/completed status + resultId.

### Finish / Results
- `computePracticeScore()` → correct/answered/incorrect/skipped/percent.
- `computePracticeTimingStats()` → total/avg/median thinking, fastest/slowest, by outcome, by type, session wall ms, review gap.
- `savePracticeResult()` → `webstudy:practice-result-v1:<hash>` snapshot (sessionKey, title, finishedAt, questionKeys, progress, config, mockExamSpec, returnHref).
- Progress cleared after finish; result immutable snapshot.

---

## 7. Results and Performance Tracking

**Results page:** `/practice/results/?id=<hash>`
- Score summary: correct/incorrect/skipped/percentage.
- Timing summary: session wall time, total thinking time, review gap, per-question stats.
- Methodology section (collapsible) explaining thinking-time measurement.
- Question breakdown table: per-question result, answer, thinking time; sortable slowest-first.
- Review accordion per question; filter to mistakes only; report issue per question.
- Mock spec context shown for mock exams.

**Analysis dashboard:** `/analysis/`
- Overview stats, exams at a glance, question formats (MCQ vs T/F), correct-answer distribution by year, lecture yield, cross-exam repetition, per-year allocation, study priorities.
- Charts via Recharts (`analysis-chart.tsx`, `exam-analysis-dashboard.tsx`).

---

## 8. Local Persistence Implementation

The reference uses **localStorage only**, NOT IndexedDB/Dexie:

| Key prefix | Storage | Contents |
|---|---|---|
| `webstudy:practice-v1:*` | localStorage | In-progress selections + reveal state per session |
| `webstudy:practice-display-v1:*` | localStorage | Question/option display order for resume |
| `webstudy:mock-exam-active-v1` | localStorage | Active mock spec (seed, count, FE/BE split, config) |
| `webstudy:practice-result-v1:*` | localStorage | Finished result snapshots |
| `webstudy:saved-v1` | localStorage | Bookmarked question keys + display snapshots |

**Limitations (relevant to our platform):**
- No schema migrations; version is baked into key suffix (`v1`).
- No bulk export/import.
- No large binary storage (fine for text, not for PDF blobs).
- localStorage quota ~5MB — risky for many attempts + results + bookmarks.
- Clearing site data destroys all progress (documented).

**Our decision (implemented):** **Dexie/IndexedDB** (`qb-prep`) is the only student store — sessions, results, generated papers, saved questions, progress and a `settings` table, with schema versions 1 → 2 and migrations plus JSON export/import. **No localStorage is used at all.**

**Source:** `web/src/lib/practice-progress.ts`, `practice-results.ts`, `practice-active-session.ts`, `mock-exam-storage.ts`, `saved-questions.ts`, `practice-session-pointer.ts`.

---

## 9. Content Ingestion and Synchronization

**Sync pipeline:** `web/scripts/sync-content.mjs`
- Copies `../data/` → `web/public/`.
- Regenerates `catalog.json` (the `Catalog` index).
- Wraps bare `<script>` files in HTML for code examples.
- Embeds source + metadata into catalog.
- Runs on `predev`/`prebuild`/`postinstall`.

**Python tooling (`scripts/`):** topic allocation, explanation building, answer normalization, integrity audits, stem repetition, diff against originals. Heavy maintainer tooling for content QA.

**Rule:** "Do not edit `web/public/data/` by hand — it is regenerated on sync." Raw materials in `data/`, processed catalog in `public/`.

**Our adaptation (implemented):** raw, untouched materials live in `subjects/<id>/` (`subjects/coa/`); validated datasets in `data/` (`subjects/`, `materials/`, `exams/`, `questions/`, `study-guides/`); `scripts/ingestion/inventory.ts`, `scripts/question-processing/{validate,assemble}.ts`, `scripts/validation/validate-content.ts` and `scripts/pdf-generation/typst-pipeline.ts` produce and check them; `web/scripts/sync-content.mjs` copies `data/` into `web/src/content/` (typed registry) and `web/public/content/` (files). Extraction notes are recorded in `data/extraction/` — transcription is manual/agent-assisted, not an automated script.

---

## 10. Design System and Important UI Patterns

**Design tokens:** shadcn/ui CSS variables (`--background`, `--foreground`, `--card`, `--card-foreground`, `--primary`, `--muted`, `--border`, `--radius`, etc.) in `globals.css` + `tailwind.config`/tailwind-merge `cn()`.

**Key UI patterns worth adapting:**
- **Persistent sidebar** (`app-shell.tsx`, `sidebar.tsx` shadcn) grouped into Home / Materials / Practice / Analysis; active-section highlighting.
- **Exam countdown** (`exam-countdown.tsx`): Cairo-timezone countdown with three phases — before / during / after — color-coded (amber/emerald), `aria-live="polite"`.
- **Practice setup card** (`practice-setup.tsx`): session options + progress circular indicator + continue/start-fresh/view-results actions.
- **One-question card** (`QuestionCard` + `AnswerReveal`): stem + options, revealed correctness, explanation, save/report buttons.
- **Practice footer** (`practice-session-footer.tsx`): Prev/Next/Check/Finish/Submit actions + canCheck gating.
- **Pause overlay** (`practice-pause-overlay.tsx`) + floating timer (`practice-header-extras.tsx`).
- **Breadcrumb switcher** (`breadcrumb-switcher.tsx`): jump between years/lectures without returning to index.
- **Results breakdown** (`practice-results-breakdown.tsx`, `practice-results-summary.tsx`): filter correct/incorrect/unanswered, sort by time.
- **Empty states** (`ui/empty.tsx`), skeletons (`ui/skeleton.tsx`), toasts (`sonner`).

**Patterns NOT to copy (reference-specific or against our requirements):**
- GA4 analytics tracking (we require NO analytics/tracking).
- Feedback pill / report issue via Google Form (we require no external transmission).
- Stats cards on home page (we require a clean subject-selection home, no dashboard).
- `written`/AI-review flow and `writtenRubric` (out of scope for MVP; essay is self-assessed).
- Code examples / IDE runner (out of scope).
- localStorage-only persistence (we upgrade to Dexie).
- Stats-heavy home page (we want minimal editorial home).

**Source files:** `web/src/components/layout/app-shell.tsx`, `exam-countdown.tsx`, `sidebar.tsx` (shadcn), `practice-setup.tsx`, `practice-session.tsx`, `practice-session-footer.tsx`, `practice-results-*.tsx`, `ui/*`.

---

## 11. Features Worth Reproducing

| Feature | Reference implementation | Why reproduce |
|---|---|---|
| Persistent sidebar navigation | `app-shell.tsx` + `sidebar.tsx` | Core subject workspace nav |
| Exam countdown (Cairo timezone) | `exam-countdown.tsx` + `exam-start.ts` | Required by spec; timezone-aware |
| Original PDF viewer (EmbedPDF) | `lecture-viewer-full.tsx` | Required for Original Materials |
| Lecture-based content organization | `lectures/[lectureId]`, `lectureMeta` | Supports chapter/lecture org |
| Question-by-question practice | `practice-session.tsx` | Core exam experience |
| Prev/Next navigation | `practice-session-footer.tsx` | Required |
| Answer checking + explanation | `AnswerReveal`, `patchQuestionChecked` | Practice mode required |
| Detailed explanations | `explanation-text.tsx`, `questionSegments` | Required |
| Exam simulation | `examSimulation` config + `patchAllQuestionsRevealed` | Required mode B |
| Timers (elapsed + per-question) | `practice-timing.ts`, `PracticeFloatingTimer` | Required |
| Per-question timing | `thinkingMs` in `QuestionAttempt` | Required |
| Resumable sessions | `practice-active-session.ts`, `resumeQuestionIndex` | Required |
| Seeded mock examinations | `mock-exam.ts` (seeded-random, largest-remainder allocation) | Required for generated exams |
| Saved/bookmarked questions | `saved-questions.ts`, `SaveButton` | Required |
| Detailed results + breakdown | `practice-results.ts`, results page | Required |
| Question repetition analysis | `/repetitive/`, `stem-match.ts` | Valuable for professor-style analysis |
| Content sync pipeline | `sync-content.mjs` + catalog.json | Required (content-driven) |
| Static deployment | `next build --webpack` → `out/` | Required (static hosting) |
| `?page=N` deep-link for PDFs | `lecture-viewer-full.tsx` scroll sync | Required for PDF navigation |
| Keyboard shortcuts | `use-practice-keyboard.ts` | Accessibility + power-user |

---

## 12. Features Worth Improving

| Feature | Reference weakness | Our improvement |
|---|---|---|
| Persistence | localStorage only, no migrations, ~5MB quota, no export/import | Dexie/IndexedDB + versioned schema + migrations + export/import |
| Multi-subject | Single subject hard-coded; no subject-selection home | Subject config system; home = subject grid; add subject via config only |
| Home page | Stats cards + dashboard-like | Minimal editorial subject grid; no meaningless stats |
| PDF viewer | EmbedPDF only; basic iframe alternative not evaluated | Evaluate EmbedPDF vs pdf.js directly; prioritize zoom/search/thumbnails/fullscreen/a11y |
| Study guides | None (only original docs) | Dedicated Visual Study Guides section with generated PDFs |
| Essay questions | AI rubric-judge (`writtenRubric`, `written-question-judge.ts`) | Self-assessment (Correct/Partial/Incorrect), no AI grading |
| Animations | None (static UI) | Two restrained CSS transitions (dialog entrance, chevron), disabled under `prefers-reduced-motion`; a Motion dependency was evaluated and rejected (ADR-08) |
| Design identity | shadcn default-ish, analytics-heavy | Distinct editorial/academic identity; no analytics/tracking |
| Question types | MCQ / T/F / written only | Extensible type system ready for numerical, code-tracing, matching, ordering, diagram |

---

## 13. Features That Should NOT Be Copied

| Feature | Reason |
|---|---|
| GA4 / analytics event tracking | Project requires NO analytics or tracking of student answers |
| Feedback pill / Google Form report | No external transmission of any data |
| Stats cards on home page | Home must be a clean subject-selection grid |
| `writtenRubric` / AI-written-answer judge | No AI grading in initial version; essay = self-assessment |
| Code examples / IDE runner / `shiki` code blocks | Out of scope for this educational platform |
| `repetitive` cross-exam stem feature (as primary) | Useful as analysis tool but not core exam flow; keep lightweight |
| localStorage-only persistence | Fails our scale/privacy/migration requirements |
| Post-exam confetti banner | Excessive/decorative animation |
| `next dev --webpack` non-standard dev flag | Use standard Next.js dev |

---

## 14. Licensing and Course-Material Considerations

**Application code (Next.js app, scripts, JSON schemas, config):** MIT License (Copyright 2026 Yehia). We may adapt the architecture, patterns, and code structure under MIT terms.

**Course materials (NOT MIT) — per `NOTICE.md`:**
- Lecture slide PDFs, exam question data, original exam PDFs are **not** MIT-licensed.
- They remain property of the instructor/institution.
- Included for personal study only; do not redistribute as official exam material.
- Project not affiliated with university/course staff/publisher.

**Implication for our platform:**
- The **uploaded Computer Architecture materials** (textbook PDF, lectures, labs, exams, syllabus) are the professor's course materials. We must treat them as non-redistributable, personal-study content.
- Generated study guides and question banks derived from them are derivative works for personal academic use — do not publish/redistribute.
- The application source code we write is new/original; we can license it as we choose (recommend MIT or similar for the app code).
- Include a `NOTICE.md` third-party content notice in our repo documenting that `subjects/` raw materials and derived study content are not part of the app license (see the repo's `NOTICE.md`).

---

## Source-File Traceability (key implementations)

| Concern | File(s) |
|---|---|
| Question type + Catalog | `web/src/types/question.ts` |
| Exam JSON data | `data/exams/2024.json` (and 2021, 2025) |
| Exam manifest | `data/manifests/exams.json` |
| Exam countdown logic | `web/src/lib/exam-start.ts` |
| Countdown UI | `web/src/components/layout/exam-countdown.tsx` |
| Session config + shuffle | `web/src/lib/practice-session-config.ts` |
| Progress persistence | `web/src/lib/practice-progress.ts` |
| Active session | `web/src/lib/practice-active-session.ts` |
| Results | `web/src/lib/practice-results.ts` |
| Timing stats | `web/src/lib/practice-timing.ts` |
| Mock exam generation | `web/src/lib/mock-exam.ts` |
| Seeded random | `web/src/lib/seeded-random.ts` |
| Practice session UI | `web/src/components/practice/practice-session.tsx` |
| Practice setup | `web/src/components/practice/practice-setup.tsx` |
| Session footer | `web/src/components/practice/practice-session-footer.tsx` |
| Answer reveal | `web/src/components/questions/answer-reveal.tsx` |
| Question card | `web/src/components/questions/question-card.tsx` |
| PDF viewer (EmbedPDF) | `web/src/components/pdf/lecture-viewer-full.tsx` |
| PDF viewer wrapper | `web/src/components/pdf/lecture-viewer.tsx` |
| PDF config | `web/src/components/pdf/lecture-pdf-config.ts` |
| PDF assets (worker/wasm URLs) | `web/src/lib/pdf-assets.ts` |
| Site links + exam window (Cairo) | `web/src/lib/site-links.ts` |
| Keyboard shortcuts | `web/src/hooks/use-practice-keyboard.ts` |
| Sync pipeline | `web/scripts/sync-content.mjs` |
| Build / static export | `web/package.json` (build script), `web/next.config.ts` |
| Saved questions | `web/src/lib/saved-questions.ts` |
