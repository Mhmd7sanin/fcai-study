# Screen Specifications (18 Screens)

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Date:** 2026-12-29
**Status:** Implemented
**Design language:** `docs/design/design-system.md` — all screens use the paper/ink system,
`PageHeader`, and the primitives in `web/src/components/ui/`.

The app is a single static export (`web/out/`); every route is prerendered per subject from
`data/` via `web/scripts/sync-content.mjs`. Route params are resolved with
`generateStaticParams`; unknown ids render the 404 page.

---

## Screen Map

| # | Screen | Route | Primary files |
|---|---|---|---|
| 1 | Home subject selection | `/` | `app/page.tsx`, `features/home/subject-card.tsx` |
| 2 | Subject workspace | `/subjects/[id]/` | `features/workspace/*`, `features/shell/*` |
| 3 | Expanded subject sidebar | inside subject shell | `features/shell/{subject-shell,sidebar-content,sidebar-nav,countdown}.tsx` |
| 4 | Original materials index | `/subjects/[id]/materials/` | `features/materials/materials-index.tsx` |
| 5 | Original PDF viewer | `/subjects/[id]/materials/[materialId]/` | `features/materials/material-viewer.tsx`, `features/viewer/pdf-viewer.tsx` |
| 6 | Visual study-guide index | `/subjects/[id]/guides/` | `features/guides/guides-index.tsx` |
| 7 | Generated PDF viewer | `/subjects/[id]/guides/[guideId]/` | `features/guides/guide-viewer.tsx`, `features/viewer/pdf-viewer.tsx` |
| 8 | Midterms list | `/subjects/[id]/exams/` (Midterms section) | `features/exams/exam-list.tsx` |
| 9 | Finals list | `/subjects/[id]/exams/` (Finals section) | `features/exams/exam-list.tsx` |
| 10 | Mocks list | `/subjects/[id]/mocks/` | `features/mocks/{mocks-page,mock-builder,generated-list}.tsx` |
| 11 | Exam setup | `/subjects/[id]/exams/[examId]/`, `/subjects/[id]/mocks/[mockId]/` | `features/exams/{exam-setup,exam-setup-parts}.tsx` |
| 12 | Practice question | `/take/?session=<id>` | `features/engine/{take-route,take-session,question-card,option-list}.tsx` |
| 13 | Exam simulation question | `/take/?session=<id>` | same engine + `question-palette.tsx` |
| 14 | Essay question | `/take/?session=<id>` | `features/engine/essay-response.tsx` |
| 15 | Results page | `/results/?resultId=<id>` | `features/results/{results-route,results-view}.tsx` |
| 16 | Question review | `/results/?resultId=<id>#q-<questionId>` | `features/results/question-review.tsx` |
| 17 | Chapter/lecture practice selection | `/subjects/[id]/practice/`, `/subjects/[id]/practice/[kind]/[targetId]/` | `features/practice/{practice-hub,practice-scope}.tsx` |
| 18 | Saved questions | `/subjects/[id]/saved/` | `features/saved/saved-list.tsx` |

Global chrome: `app/layout.tsx` (metadata, `lang="en"`), skip link in `SubjectShell`, 404 via
`app/not-found.tsx`.

---

## 1. Home — Subject Selection (`/`)

- **Purpose:** pick a subject; nothing else competes for attention.
- **Content:** masthead ("Faculty of Computers & Artificial Intelligence · Year 3"),
  `FCAI Study` `<h1>`, one-line description; "Subjects" `<h2>` with semester + "Cairo time";
  subject cards; footer with **Backup & restore progress** button.
- **Cards (`subject-card.tsx`):** icon, course code + short name, subject name (`<h3>`),
  description, footer with "Final exam · <date>" (`formatExamDate`, Cairo time) and a compact
  `ExamMoment` countdown, plus an "Enter →" cue. Available subjects wrap the card in a link
  to `/subjects/<id>/` (`aria-label="Enter <name> (<courseCode>)"`); `coming-soon` subjects
  (future subjects; OS launched 2026-12-31) render a non-interactive card (`aria-disabled`) with a **Coming soon** badge and
  "Content in preparation".
- **States:** no loading (static); subjects come from `src/content/subjects.json`.
- **A11y:** single `<h1>`, cards are real links, card heading level 3.

## 2. Subject Workspace (`/subjects/[id]/`)

- **Purpose:** overview of the subject and entry point to everything.
- **Shell:** `SubjectShell` → desktop `<aside aria-label="Subject sidebar">` (292px) +
  `<main id="main">`; below `lg`, a 56px header with menu button
  (`aria-label="Open subject navigation"`, `aria-expanded`) opens the drawer.
- **Content (`workspace-overview.tsx`):**
  - `PageHeader`: eyebrow `courseCode · semester`, title = subject name, description.
  - **Final exam** section (`aria-label="Final exam"`): `CountdownPanel` + facts card (exam
    date/slot via `formatExamDate` in `Africa/Cairo`, syllabus summary, links to
    `materials/exam-schedule/` and `materials/syllabus/`).
  - **Active attempts** (`ActiveSessions`): in-progress/paused sessions with Resume links.
  - **Start here** tiles (4): Original Materials (files count), Visual Study Guides (guides
    count), Practice (questions count), Generate a mock (ready mocks count).
  - **Chapters** index (`chapter-index.tsx`): per chapter, section list and question counts.
  - **Recent attempts** list (empty state before the first attempt).
- **Coming soon (`coming-soon-workspace.tsx`):** retained for future not-yet-launched subjects —
  back link, subject name `<h1>`, short notice and a "Status: Coming soon" card. (OS used this
  view until 2026-12-31; it now renders the full workspace.)
- **States:** empty states on activity lists when no attempts yet.

## 3. Expanded Subject Sidebar / Mobile Drawer

- **Desktop:** persistent, scrollable sidebar (`features/shell/sidebar-content.tsx`):
  - `← All subjects`; course code + semester eyebrow; subject name link; professor.
  - **Countdown panel** (`countdown.tsx`, `useNow(1000)`): eyebrow = schedule label, formatted
    Cairo date, `role="timer"` countdown `HH:MM:SS` / days; during exam window
    "Exam in progress" (rust pulse, motion-safe); after end "Exam finished"; missing date
    "Date not announced yet".
  - **Navigation** (`aria-label="Subject sections"`):
    - **Study** — Original Materials, Visual Study Guides.
    - **Exams** — collapsible groups **Midterms**, **Finals**, **Mocks** (`aria-expanded`
      buttons with counts; auto-open when a child is active; items carry `aria-current="page"`;
      duplicate papers show a `dup` tag; Mocks group includes **Generate a mock**).
    - **Practice** — By Chapter or Lecture, Saved Questions.
  - **Footer:** Backup & restore progress button + "No account, no tracking. Everything you
    do stays in this browser."
- **Mobile drawer:** `role="dialog"` `aria-label="Subject navigation"`, overlay click, Escape
  and close button (`aria-label="Close navigation"`) dismiss; body scroll locked; closes on
  any navigation; header shows menu button and `CountdownChip`.

## 4. Original Materials Index (`/subjects/[id]/materials/`)

- `PageHeader` eyebrow "Study", title "Original Materials".
- Categories rendered in fixed order from `materials/index.json`: **Textbook, Lectures, Labs,
  Past exams, Exam schedule, Syllabus** — each `<section aria-labelledby>` with `<h2>`, then
  rows/cards showing code (e.g. `BOOK`, `LEC 03`), title, subtitle, page count, description.
- Text materials (syllabus) open a text route; files link to the viewer. 28 materials total.
- **Empty state:** `EmptyState` ("No materials published yet"). Missing index shows the same.

## 5. Original PDF Viewer (`/subjects/[id]/materials/[materialId]/`)

- Back link to materials; `PageHeader` with material title/subtitle; "Open in new tab" link.
- `PdfViewer` (`features/viewer/pdf-viewer.tsx`): EmbedPDF `PDFViewer` loaded with
  `next/dynamic` (`ssr: false`), `wasmUrl` = absolute `/pdfium.wasm` (self-hosted, no CDN),
  `fontFallback: null`, `tabBar: "never"`, light theme; height ~78dvh. Editing tool
  categories (form, redaction, insert, shapes, document open/export/protect) are disabled.
- Text material variant: renders the syllabus text verbatim in a card.
- When the material is linked to a historical exam, a card links to the exam setup page.
- Deep links: `/subjects/coa/materials/lec-01/` etc. are statically generated for all 28 ids.
- **Loading:** `LoadingBlock` "Loading PDF engine…" during the dynamic import; static PDFs
  are served from `/content/coa/originals/...` (images for the two JPG scans).

## 6. Visual Study Guides Index (`/subjects/[id]/guides/`)

- `PageHeader` eyebrow "Study", title "Visual Study Guides", short intro explaining that
  guides are original explanatory PDFs separate from the professor's materials.
- One card per guide: chapter label, `<h2>` title, section range, description, page count,
  "Open guide →" link. 4 guides (ch1, ch2, ch4, ch5).
- **Empty state:** `EmptyState` ("No study guides yet") when the index is missing/empty.

## 7. Generated PDF Viewer (`/subjects/[id]/guides/[guideId]/`)

- Back link to guides; `PageHeader` with guide title, eyebrow (`Chapter N · range`),
  description; "Open PDF in new tab" link.
- `PdfViewer` pointed at `/content/coa/study-guides/<file>.pdf`.
- Below the viewer: links to practice that chapter's questions and to the original materials.

## 8 & 9. Midterms and Finals Lists (`/subjects/[id]/exams/`)

- One page with two `<section>` groups, `<h2>` **Midterms** and **Finals**.
- `PageHeader` eyebrow "Exams", title "Past papers".
- Each row: exam title, group badge, date label when printed on the paper, duration,
  question count + total marks, and for `duplicateOf` papers an explanatory note ("Same paper
  as Final 2011 — kept as a separate file"). Whole row links to exam setup.
- 2 midterms (2026 Part 1, Part 2), 7 finals (2009, 2011, 2012 dup, 2013, 2014, 2016, 2017).

## 10. Mocks List (`/subjects/[id]/mocks/`)

- `PageHeader` eyebrow "Exams", title "Mocks".
- **Ready mocks** (`#ready-heading`): predefined mock-001..003 — title, Seed badge, template
  name, duration, marks; link "Open setup →" to `/subjects/coa/mocks/mock-001/` etc.
- **Build a mock** (`#builder-heading`, `mock-builder.tsx`): `Template` select (Final-style
  paper 120 min / Midterm-style paper 60 min), `Scope` select (Full subject / Chapter /
  Lecture), conditional Chapter/Lecture selects, `Seed` number input with hint "Same seed +
  template + scope = same paper." and a random-seed icon button. Live preview shows scope
  label, marks, slot/fallback warnings and the picked questions (type, marks, text); actions
  **Start simulation (120 min)** and **Start practice**. Saving a paper stores it locally.
- **Your generated papers** (`#mine-heading`, `generated-list.tsx`): region listing saved
  generated papers (template, seed, scope, marks, date) with **Simulation** / **Practice**
  buttons and delete; empty text when none.
- No templates → `EmptyState`.

## 11. Exam Setup (`/subjects/[id]/exams/[examId]/` and `/mocks/[mockId]/`)

- Header: eyebrow = group label + date/seed; title = exam title; description = instructions
  where present. Link to the original paper scan when the exam has a material.
- **Mode choice** (`exam-setup.tsx`): two radio cards — **Exam simulation** (countdown runs,
  no answers, *Start simulation*) and **Practice mode** (check as you go, elapsed timer,
  *Start practice*). One primary button whose label follows the mode.
- **Attempt in progress** (`aria-label="Attempt in progress"`): when an active/paused session
  exists for this exam+mode — status line, **Resume attempt** and **Start over** (confirm
  dialog "Start over?").
- **Paper blueprint** (`exam-setup-parts.tsx`): numbered list of questions (type, marks,
  text excerpt, source ref); mock template slots with fallback notes.
- **Your attempts on this paper**: table/list of finished results — score `3/22 · 14%`
  badge, mode, date, link **Open review →**.
- Starting a session creates a Dexie session and routes to `/take/?session=<id>`.

## 12–14. Attempt Engine (`/take/?session=<id>`)

One route, three faces depending on question type and mode. `take-route.tsx` resolves the
session id, loads it from Dexie, rehydrates timing segments and redirects to `/results/`
when completed; `take-session.tsx` renders the workspace.

- **Header:** back/exit link **Leave this attempt** (`aria-label`), title (session title),
  subtitle `mode · subject · Question N of M`; timed simulations show a mono countdown
  (`role="timer"`, rust when < 5 min); **Pause attempt** (simulation only); **Submit**.
- **Pause screen:** `<h1>Attempt paused</h1>` with copy explaining the clock is frozen and
  answers saved, **Resume attempt** and leave/submit actions. A reload stays paused.
- **Question card** (`question-card.tsx`): type badge, marks, flag toggle, question text via
  restricted Markdown, optional code context block, source reference footnote.
  - **Objective (`option-list.tsx`):** MCQ radios, MSQ checkboxes, T/F radios. Practice mode:
    select → **Check answer** → selection locks, correct/incorrect banner (e.g. "Correct — 1
    mark awarded", partial "half credit"), explanation revealed, options annotated. Simulation:
    selection saved immediately, no feedback.
  - **Essay (`essay-response.tsx`):** "Your written answer" textarea (autosaved on a 300 ms
    debounce; flushed on `pagehide`/`visibilitychange`), practice/self-paced shows **Reveal
    model answer** → `region[aria-label="Model answer"]`, marking scheme, common mistakes and
    the "How did you do?" self-assessment radios (Full marks / Partially correct / Incorrect)
    with a status line "Recorded: …". Simulation hides model answers until after submit.
- **Navigation:** Previous / Next buttons; `question-palette.tsx` — numbered grid showing
  answered/current/flagged state, click to jump.
- **Dialogs:** "Submit this attempt?" (count answered, unanswered warning) → **Submit & see
  results**; "Leave this attempt?" → **Save & exit** (simulation pauses the clock; practice
  keeps it resumable). Timed sessions auto-submit when `now >= deadlineAt`.
- **Timer model:** deadline persisted on the session; pause stores `pausedAt`, resume extends
  `deadlineAt` by the pause length; per-question `timeSpentMs` excludes pauses and closed-tab
  time after rehydration.
- **States:** loading; "Attempt not found" error state with links back; "Question
  unavailable" error state.

## 15. Results Page (`/results/?resultId=<id>`)

- Reads the immutable `ResultRecord` snapshot from Dexie. Missing id → `ErrorState` "Review
  not found".
- **Header:** eyebrow `Result · immutable snapshot`, `<h1>` attempt title, meta line
  (subject, mode/origin, date, duration). Retake action by origin: "Retake this paper",
  "Retake this mock", "Generate another", "Practice again". Links to **Saved questions**.
- **Score summary** (`aria-label="Score summary"`): large `marks of total marks` + percent,
  status chips (correct / partial / wrong / unanswered / pending), pending-essay banner
  ("N written answers are waiting for self-assessment" — hidden when zero).
- **Timing** (`aria-label="Timing"`): Total time, Average / question, Quickest, Longest,
  paused/auto-submit notes.
- **Review controls:** filter buttons (`role="group" aria-label="Filter questions"`): All,
  Incorrect, Partial, To self-assess, Unanswered, Correct, Flagged; sort select (`#review-sort`:
  original order, fastest, longest, marks, status).
- Self-assessment updates the result's essay status in place (partial = half marks, rounded
  to one decimal); score header and pending banner recompute.
- Question anchors `#q-<questionId>` for deep links; switching question re-renders.

## 16. Question Review (`features/results/question-review.tsx`)

- One card per question (`<article id="q-<id>">`): number, type, marks, status badge
  (Correct / Partial / Incorrect / Unanswered / Pending), saved toggle
  (`aria-label="Save question N"` / `"Remove question N from saved questions"`,
  `aria-pressed`), time spent.
- Shows question text, your answer, correct answer (moss check) vs your wrong answer (rust
  cross), explanation, source reference.
- **Essay:** Your answer (or "No answer"), `region[aria-label="Model answer"]`, marking
  scheme, common mistakes, and self-assessment radios (`aria-label="Self-assessment"`:
  Full marks / Partially correct / Incorrect) when still pending or to revise.
- Filter/sort applied client-side; empty filter result shows a short message.

## 17. Chapter/Lecture Practice Selection

- **Hub (`/subjects/[id]/practice/`):** `PageHeader` "Practice"; cards for **By Chapter or
  Lecture** and **Saved Questions**; `<h2>` Chapters list (each chapter: title, range,
  question count → `/practice/chapter/ch1/`) and Lectures list (→ `/practice/lecture/lec-01/`).
- **Scope page (`/practice/chapter/[id]/` or `/lecture/[id]/`):** `PageHeader` with the
  chapter/lecture title and question count; **Start practice** button (all questions in
  scope, ordered); list of questions with type badge, marks, excerpt, source and a
  per-question **Practice** button (single-question practice session).
- Starting always creates a `practice`-origin session and navigates to `/take/?session=`.
- Unknown chapter/lecture → 404; empty scope shows an `EmptyState`.

## 18. Saved Questions (`/subjects/[id]/saved/`)

- `PageHeader` eyebrow "Practice", title "Saved Questions".
- One card per saved question in saved order: badges for type, marks, section, chapter and
  the saved date; a 3-line excerpt of the question; **Practice this question** (creates a
  one-question practice session, titled `Saved · CH1 §1.6 · Multiple choice`, →
  `/take/?session=`), **Remove**, and a "Practice CH1 instead" link to the chapter scope.
- **Empty state:** `EmptyState` ("Nothing saved yet") explaining the bookmark button, with
  a link to practice.

---

## Cross-screen States & Behaviours

| Behaviour | Specification |
|---|---|
| Data loading | Content is bundled; Dexie reads show `LoadingBlock` while pending |
| Missing content | 404 page for unknown subject/exam/material/guide; `ErrorState` for missing session/result |
| Backup dialog (global) | Native dialog "Backup & restore": Export → downloads `qb-backup-YYYY-MM-DD.json`; Import (merge or replace) with file picker + status line; Erase everything (two-step confirm) |
| Persistence | All student data in IndexedDB `qb-prep` (sessions, results, generatedExams, savedQuestions, progress, settings) |
| Responsive | ≥1024px sidebar layout; <1024px drawer + compact header; exam header buttons collapse to icons with sr-only labels |
| Reduced motion | Global CSS override; dialog animation disabled |
