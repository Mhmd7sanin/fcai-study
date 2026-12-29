# Design System

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Date:** 2026-12-29
**Status:** Implemented

Source of truth: `web/src/app/globals.css` (tokens, prose styles) and
`web/src/components/ui/*` (primitives). Design rationale: `docs/research/design-research.md`.

---

## 1. Direction

Editorial and academic: warm **paper** surfaces, dark **ink** text, serif headings, tiny
uppercase eyebrows, 1px rules, and one navy accent. No gradients, no glass, no decorative
illustration, no tracking. Light theme only.

The UI kit is **project-owned** (`web/src/components/ui/`) built on native HTML elements,
Tailwind 4 tokens, `class-variance-authority`, `clsx` + `tailwind-merge`. shadcn/ui, Base UI,
Motion, Recharts and date-fns were removed to keep the dependency surface small; see ADR-08.

---

## 2. Tokens (`globals.css` `@theme`)

| Group | Tokens |
|---|---|
| Font families | `--font-serif` (Iowan/Palatino/Georgia stack), `--font-sans` (system UI), `--font-mono` (system mono) |
| Surfaces | `paper #f4f0e6`, `surface #fdfbf6` |
| Text | `ink #1c1915`, `ink-soft #464037`, `muted #7d7568` |
| Lines | `rule #ddd5c4`, `rule-strong #bfb49e` |
| Accent | `navy #1d3857`, `navy-soft #2c4f78`, `navy-wash #e7edf4` |
| Semantic | `rust`/`rust-wash` (error, eyebrow, exam live), `moss`/`moss-wash` (correct), `gold`/`gold-wash` (partial, flags) |

Base rules: `body` uses paper/ink/sans; `h1–h4` use serif; selection is navy on surface;
`:focus-visible` is a 2px navy outline offset 2px; `html` uses `scroll-behavior: smooth`
(disabled under reduced motion).

Utility & prose classes:

- `.eyebrow` — 11px, 600, 0.18em tracking, uppercase, rust.
- `.skip-link` — visually hidden until focused; jumps to `#main`.
- `.prose-answer` — Markdown output for question text, answers, model answers, explanations
  (headings normalized to sans; code, tables, blockquotes, links styled; wraps long tokens).
- `.prose-inline` — compact Markdown variant for options and inline labels.
- `dialog.app-dialog` — native dialog chrome, backdrop `rgba(28,25,21,.45)`, 160ms rise-in.

Motion: only the dialog entrance and chevron rotation; `prefers-reduced-motion: reduce`
forces 0.01ms durations and instant scrolling.

---

## 3. Primitives (`web/src/components/ui/`)

| Component | File | API / notes |
|---|---|---|
| Button | `button.tsx` | `Button` + `buttonVariants` (cva). Variants: `primary`, `secondary`, `outline`, `ghost`, `danger`; sizes: `sm`, `md`, `lg`, `icon`. Link-styled actions apply `buttonVariants()` to `<Link>`. |
| Badge | `badge.tsx` | Tones: `neutral`, `navy`, `moss`, `rust`, `gold`, `outline`; compact uppercase-ish labels. |
| Dialog | `dialog.tsx` | Wraps native `<dialog>`; props `open`, `onClose`, `title`, `description?`, `children`, `titleId`; renders `<h2>` title wired with `aria-labelledby`, close button (`aria-label="Close dialog"`), backdrop click and Escape close. |
| Form | `form.tsx` | `Field` (label via `htmlFor`, optional hint/error), `TextInput`, `TextArea`, `Select`. |
| PageHeader | `page-header.tsx` | `eyebrow?`, `title` (the page `<h1>`), `description?`, `actions?`. |
| Loading | `loading.tsx` | `LoadingBlock` — quiet text + spinner with `role="status"`. |
| States | `empty-state.tsx` | `EmptyState` (icon, title, body, action) and `ErrorState`. |
| Markdown | `markdown.tsx` | `react-markdown` + `remark-gfm`, raw HTML disabled; outputs `.prose-answer` or `.prose-inline`. |

Feature components under `web/src/features/<feature>/` compose these primitives; no page
re-implements buttons, dialogs or form fields.

---

## 4. Component Standards

- Every interactive element is keyboard reachable and has a visible focus ring.
- Icons come from `lucide-react`; decorative icons use `aria-hidden="true"`, icon-only
  buttons always carry `aria-label`.
- Colour is paired with text or icon (correct = moss + check icon + "Correct"; errors =
  rust + message).
- Numbers (scores, timers, seeds) use `font-mono tabular-nums`.
- Cards use `rounded-[4px] border border-rule bg-surface`; interactive cards add
  hover border/ink shift, not shadows.
- No client component fetches remote data; all content is bundled at build time.

---

## 5. Screens

All 18 screens, routes and behaviours are specified in
[`screen-specifications.md`](screen-specifications.md) and summarized in
[`navigation.md`](navigation.md).

---

## 6. Accessibility Requirements

- Skip link and single `<main id="main">` per page.
- Landmarks: banner `<header>`, sidebar `<aside aria-label="Subject sidebar">`, navigation
  `<nav aria-label="Subject sections">`, `role="dialog"` drawer/modal.
- State attributes: `aria-expanded` (exam groups, mobile menu), `aria-current="page"`,
  `aria-pressed` (flags, bookmarks), `aria-label` on time displays and bookmark buttons.
- Native `<dialog>` gives focus trapping and Escape handling; the drawer closes on overlay
  click, Escape, or its close button and locks background scroll.
- `role="timer"` on countdowns; `role="status"` on save/answer feedback.
- WCAG AA contrast for text tokens on paper/surface (ink and ink-soft pass; muted is used
  for non-essential meta only).
- Reduced motion honoured globally.

---

## 7. Visual QA Checklist (per screen)

- [ ] Desktop layout at ≥1280px and 1024px correct
- [ ] Narrow (<1024px): sidebar becomes drawer; header shows menu + countdown chip
- [ ] Sidebar: active highlight, exam groups expand/collapse, mobile drawer closes on nav
- [ ] Question interaction: select, check, next/previous, palette jump, flag
- [ ] Long questions, code blocks and tables wrap without breaking layout
- [ ] PDF viewer fills its panel on desktop and narrow viewports
- [ ] Empty, loading and error states present and readable
- [ ] Focus order and visible focus ring on every control
- [ ] No horizontal page scroll at 360px width
