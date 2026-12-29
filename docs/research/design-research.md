# Design Research

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Date:** 2026-12-29
**Status:** Implemented (see `docs/design/design-system.md` and `screen-specifications.md`)

---

## 1. Design Brief

The app is a **study desk, not a dashboard**. It should feel like a well-printed course
handout: warm paper, dark ink, serif headings, small-caps section labels, fine rules and a
single quiet accent per state. Students open it before an exam; calm legibility and trust in
the material matter more than novelty.

**Must feel:** editorial, academic, restrained, honest (real sources, real dates, no fake
urgency).

**Must not feel:** SaaS analytics dashboard, gradient-heavy template, gamified, cluttered.

---

## 2. What Was Studied

| Source | What we took | What we rejected |
|---|---|---|
| Reference repository `zzokm/web-study` | Subject workspace with persistent sidebar, exam countdown, one-question-at-a-time engine, EmbedPDF viewer, seeded mocks | Card-heavy stats home, analytics/event tracking, localStorage-only persistence, single-subject routing |
| Printed exam papers and university handouts | Serif display headings, numbered sections, footnotes-as-evidence (source note blocks), margin-quiet layout | Literal paper textures, skeuomorphic shadows |
| Editorial documentation sites | Narrow readable column (`max-w-5xl`), clear eyebrow + title hierarchy, generous vertical rhythm | Large marketing heroes |
| Existing study apps (Quizlet, Anki web, past-paper sites) | Speed of starting a quiz, clear progress ("Question 3 of 27"), instant answer feedback | Streak pressure, confetti, upsells |

Local reference clone lives at `subjects/_ref_web-study/` (gitignored, not part of the
project).

---

## 3. Design Principles

1. **Paper, ink, one accent.** Backgrounds are warm paper tones; text is near-black ink;
   navy marks navigation and primary actions; rust/gold/moss are reserved for meaning
   (error/attention/correct).
2. **Serif for voice, sans for controls, mono for clocks.** Headings use a book serif stack;
   body and UI use the system sans stack (no web-font downloads, no CDN); timers and marks
   use tabular monospace.
3. **Evidence is visible.** Every question review shows its source reference; the countdown
   names the schedule PDF it comes from; study guides cite textbook sections.
4. **One decision per screen.** Home = choose subject. Subject = choose section. Exam page =
   choose mode. `/take` = answer one question. Results = review.
5. **Quiet states.** Empty, loading and error states are full sentences with an action; no
   skeleton shimmer loops, no spinners-and-nothing.
6. **No surprise storage.** "No account, no tracking. Everything you do stays in this
   browser." is printed in the sidebar; backup is one click away.
7. **Motion only explains.** A 160 ms dialog fade/rise and chevron rotation are the only
   animations, disabled under `prefers-reduced-motion`.

---

## 4. Visual Language

### Palette (from `web/src/app/globals.css`)

| Token | Value | Role |
|---|---|---|
| `paper` | `#f4f0e6` | Page background |
| `surface` | `#fdfbf6` | Cards, sidebar, dialogs |
| `ink` | `#1c1915` | Headings, primary text |
| `ink-soft` | `#464037` | Body text on cards |
| `muted` | `#7d7568` | Meta, hints |
| `rule` / `rule-strong` | `#ddd5c4` / `#bfb49e` | 1px borders, dividers |
| `navy` / `navy-soft` / `navy-wash` | `#1d3857` / `#2c4f78` / `#e7edf4` | Links, primary button, active nav |
| `rust` / `rust-wash` | `#9d3c1c` / `#f6e9e1` | Eyebrow labels, errors, exam-in-progress |
| `moss` / `moss-wash` | `#2c5f46` / `#e6efe9` | Correct answers, success |
| `gold` / `gold-wash` | `#8f6a1c` / `#f4ecd9` | Partial credit, flags, warnings |

Light theme only (`color-scheme: light`); dark mode was considered and deferred because
the paper metaphor (and the PDFs it displays) is inherently light.

### Type

- Display serif: `"Iowan Old Style", "Palatino Linotype", Palatino, "Book Antiqua", Georgia, serif`.
- UI sans: system UI stack; body 14–15px, meta 11–12px, small-caps eyebrows 11px / 0.18em tracking.
- Mono: system monospace, `tabular-nums`, used for countdowns, timers and MIPS/hex snippets.
- Answer prose uses `.prose-answer` (16px/1.68) rendered by a restricted Markdown component.

### Layout & density

- Subject shell: `292px` sidebar + fluid main; main content capped at `max-w-5xl`.
- Desktop-first; below `lg` (1024px) the sidebar becomes a left drawer (`dialog` role,
  overlay click + Escape + close button), and the header shows a compact countdown chip.
- Radii: 3–4px. Shadows only on the mobile drawer and dialog backdrop.

---

## 5. Interaction Research Decisions

| Question | Decision | Why |
|---|---|---|
| Where should a student land? | Home = subject grid; subject = workspace overview with "Start here" actions and exam countdown | One decision per screen; no stats dashboard |
| How is an exam launched? | Each paper page has an explicit **Exam simulation** vs **Practice mode** choice and one primary button | Students must understand whether the clock runs and answers are hidden |
| How do we show progress without pressure? | "Question 3 of 22" + a dot/flag palette, no streaks or scores mid-exam | Focus on the current question |
| How is a written answer graded? | Student self-assesses after revealing the model answer and marking scheme: Full marks / Partially correct (half credit) / Incorrect | No AI grading; honest about what a static app can do |
| How are timers shown? | Mono countdown in the header; persists as an absolute deadline; pauses freeze it; expired attempts auto-submit | Trust: closing the tab must not steal time |
| How do bookmarks work? | A bookmark toggle on every question (results and practice) backed by the `savedQuestions` table | Revisit weak spots |
| When is a result final? | On submit, an immutable snapshot of questions + answers is stored | Bank updates never rewrite history |
| How is uncertainty communicated? | Duplicate papers are labelled "dup" and linked; source notes explain inferred items; pending essays are counted in a banner | Never fabricate certainty |

---

## 6. Accessibility Baseline

- Skip link to `#main`; semantic landmarks (`header`, `aside`, `main`, `nav` with labels).
- Focus-visible navy outline (2px, offset 2px) globally.
- Native `<dialog>` for modals (focus trapping, Escape); mobile drawer uses `role="dialog"`,
  `aria-modal`, labelled close controls.
- Stateful controls carry `aria-expanded`, `aria-current`, `aria-pressed`, `aria-label`.
- Countdown exposes `role="timer"` with a spoken label; decorative icons are `aria-hidden`.
- Colour is never the only signal: correct/incorrect also use text and icons; score chips
  pair colour with a label.
- `prefers-reduced-motion` collapses all animation/transition durations.

---

## 7. Open Questions / Future Work

- Automated visual regression and PDF-viewer screenshots (currently manual QA on desktop +
  narrow viewport).
- Optional dark theme (would require a dedicated paper-ink palette and viewer theming).
- More diagram-led study-guide figures (possible with the existing Typst drawing helpers).
