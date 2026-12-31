# Navigation & Information Architecture

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Date:** 2026-12-29
**Status:** Implemented
**Details per screen:** [`screen-specifications.md`](screen-specifications.md)

---

## 1. Route Map

All routes are statically exported (`output: "export"`, `trailingSlash: true`); dynamic
segments are enumerated with `generateStaticParams()` from the synced content registry.

| Route | Screen | Notes |
|---|---|---|
| `/` | Home subject selection | Subject grid, backup dialog |
| `/subjects/[id]/` | Subject workspace | `coa` and `os` both available (full workspace) |
| `/subjects/[id]/materials/` | Original Materials index | Categories from `materials/index.json` |
| `/subjects/[id]/materials/[materialId]/` | Material viewer | EmbedPDF viewer or text view |
| `/subjects/[id]/guides/` | Visual Study Guides index | 4 guides for `coa` |
| `/subjects/[id]/guides/[guideId]/` | Guide viewer | EmbedPDF viewer |
| `/subjects/[id]/exams/` | Past papers (Midterms + Finals) | Grouped sections |
| `/subjects/[id]/exams/[examId]/` | Exam setup (historical) | Simulation / practice modes |
| `/subjects/[id]/mocks/` | Mocks list + builder + generated papers | `#builder`, `#ready`, `#mine` anchors |
| `/subjects/[id]/mocks/[mockId]/` | Exam setup (predefined mock) | Same setup component as exams |
| `/subjects/[id]/practice/` | Practice hub | Chapters + lectures |
| `/subjects/[id]/practice/[kind]/[targetId]/` | Chapter/lecture practice selection | `kind` = `chapter` \| `lecture` |
| `/subjects/[id]/saved/` | Saved questions | Bookmarked questions |
| `/take/?session=<id>` | Attempt engine | Practice, simulation, essay (one route, three faces) |
| `/results/?resultId=<id>` | Results + question review | `#q-<questionId>` anchors |
| any unmatched path | `not-found.tsx` | Exported as `404.html` |

`/take` and `/results` are client-rendered shell pages wrapped in `<Suspense>` because they
read `useSearchParams()`; all subject pages are prerendered static HTML.

---

## 2. Home (`/`)

Not a dashboard. Masthead with `FCAI Study` `<h1>` and one-line description; "Subjects" grid with
one card per `data/subjects/*.subject.json` ordered by `order`:

- **Computer Architecture and Organization (CS331)** — available; shows description, final
  exam date in Cairo time, live compact countdown, "Enter →".
- **Operating Systems (CS341)** — available since 2026-12-31; interactive card entering the same workspace as CAO (7 chapters, 7 guides, 326-question bank). The non-interactive coming-soon card remains the pattern for future subjects.

Footer: "Backup & restore progress" (dialog). No analytics, no login.

---

## 3. Subject Workspace & Sidebar

Every available-subject page renders `SubjectShell` (`features/shell/subject-shell.tsx`):

- **Desktop (≥1024px):** fixed-width 292px left sidebar (`<aside aria-label="Subject sidebar">`)
  + main column (max-w-5xl). Sidebar scrolls independently.
- **Tablet/mobile (<1024px):** sidebar hidden; sticky 56px header with menu button
  (`aria-label="Open subject navigation"`, `aria-expanded`) and subject name; the sidebar
  opens as a left drawer (`role="dialog"`, `aria-modal`, `aria-label="Subject navigation"`)
  with overlay, close button, Escape key and scroll lock. The drawer closes on navigation.
- A skip link ("Skip to content") jumps to `<main id="main">` on both layouts.

### Sidebar structure (`features/shell/sidebar-content.tsx`)

1. `← All subjects` link.
2. Subject identity: eyebrow `CS331 · Fall 2026/2027`, subject name link, professor.
3. **Exam countdown panel** (`features/shell/countdown.tsx`):
   - Cairo timezone formatting (`Intl.DateTimeFormat` with the schedule timezone).
   - Ticks every second via `useNow(1000)`; renders `role="timer"` with spoken label.
   - States: upcoming countdown (`Nd HH:MM:SS` / `HH:MM:SS`), "Exam in progress" during the
     exam window (`examEnd` or +3h), "Exam finished", "Date not announced yet" when
     `examDate` is null.
   - Values come from `subject.examSchedule` (real schedule PDF for CAO: Tue 5 Jan 2027,
     09:00–11:00, `Africa/Cairo`).
4. **Navigation** (`<nav aria-label="Subject sections">`):
   - **Study** — Original Materials → `materials/`; Visual Study Guides → `guides/`.
   - **Exams** — collapsible groups **Midterms**, **Finals**, **Mocks** (`aria-expanded`
     buttons, item counts, auto-open when a child route is active). Items are the papers from
     `data/exams/<id>/index.json` (duplicates marked `dup`). The Mocks group adds
     **Generate a mock** → `mocks/#builder`.
   - **Practice** — By Chapter or Lecture → `practice/`; Saved Questions → `saved/`.
5. **Footer** — Backup & restore progress button and the privacy line: "No account, no
   tracking. Everything you do stays in this browser."

Active links use `aria-current="page"` and the navy-wash highlight.

---

## 4. Organization Model (Chapters vs Lectures)

- `organizationType` in the subject config declares the primary structure (`"lecture"` for
  CAO). Both `chapters` (with sections and syllabus ranges) and `lectures` (mapped to a
  chapter) exist in the model.
- Practice offers **both** dimensions: chapter scopes (`/practice/chapter/ch1/`) and lecture
  scopes (`/practice/lecture/lec-01/`).
- Study guides are keyed by chapter (`chapterId` + `sectionRange`).
- Questions carry `chapterId`, optional `lectureId`, optional `sectionId` and `topics`.
- No artificial lecture structure is created: the 11 CAO lectures are the uploaded files.

---

## 5. Navigation Flows

```
Home
 └─ Subject workspace
     ├─ Original Materials ──► Material viewer (PDF / text)
     ├─ Visual Study Guides ─► Guide viewer (PDF)
     ├─ Past papers ─────────► Exam setup ──► /take?session= ──► /results?resultId=
     │    (Midterms / Finals)          ▲            │                 └─ #q-<id> review
     ├─ Mocks ──────────────► Mock setup ┘            └─ exit → /subjects/<id>/
     │    ├─ Ready mocks
     │    ├─ Build a mock ──► Start simulation/practice ──► /take?session=
     │    └─ Your generated papers ──► Simulation / Practice
     ├─ Practice ──► Chapter/Lecture scope ──► /take?session=
     └─ Saved Questions ──► Practice this question ──► /take?session=
```

- Leaving `/take` in a simulation **pauses** the attempt and returns to the subject
  workspace; the clock only resumes when the student resumes.
- Submitting `/take` (or timer expiry) routes to `/results/?resultId=<id>`.
- Results offers a retake link specific to the origin (paper, mock, builder, practice).

---

## 6. Responsive Rules

| Breakpoint | Behaviour |
|---|---|
| ≥1024px (`lg`) | Persistent sidebar (292px) + main; exam header shows text buttons (Pause, Submit) |
| <1024px | Sidebar becomes drawer; compact header with menu + subject name; workspace shows countdown panel inline |
| <640px (`sm`) | Submit label collapses to icon + sr-only text; buttons/grids stack; tables scroll |

The exam interface never hides the timer or the exit control; controls collapse to labelled
icons before they wrap.

---

## 7. Accessibility

- Keyboard: all links/buttons/radios/inputs reachable; native `<dialog>` for modals (focus
  trap, Escape, backdrop click); drawer traps focus without hiding the page from Esc.
- Focus: global `:focus-visible` 2px navy outline; visible on all interactive surfaces.
- Labels: `<nav aria-label="Subject sections">`, `<aside aria-label="Subject sidebar">`,
  countdown `role="timer"`, form fields with `Field` labels, icon-only buttons have
  `aria-label`, bookmark/flag buttons expose `aria-pressed`.
- Reduced motion: `prefers-reduced-motion` disables animations and smooth scrolling.
