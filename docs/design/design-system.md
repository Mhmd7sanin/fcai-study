# Design System

**Project:** Professor-Based Exam Preparation & Study Platform  
**Date:** 2026-12-27  
**Status:** Proposed

---

## 1. Design Direction

- **Minimal, editorial, academic but modern.**
- Clean typography, strong visual hierarchy, carefully controlled spacing.
- Subtle borders, restrained colors, clear navigation, consistent iconography.

**Avoid:**
- Random gradients, excessive glassmorphism, excessive rounded cards.
- Giant decorative headings, too many dashboard cards, unnecessary animation.
- Generic AI-generated illustrations, inconsistent spacing, excessive colors.

---

## 2. Design Tokens (to be defined in `globals.css` + Tailwind)

| Token Category | Decisions (to finalize in UI/UX review) |
|---|---|
| Typography | Serif for headings (academic), sans for body/UI; defined scale |
| Color | Slate/stone neutrals + one accent (deep blue/ink); error/success/warning semantic |
| Background | White/near-white surface; subtle secondary surface |
| Border | 1px, muted gray; focus rings |
| Spacing | 4px-based scale (4, 8, 12, 16, 20, 24, 32, 48, 64) |
| Radius | 4–6px (small, restrained) |
| Button variants | Primary, secondary, outline, ghost, danger |
| Sidebar | Persistent on desktop; drawer on mobile |
| Modal/Dialog | shadcn dialog primitives, accessible |
| Feedback states | Success/error/info, subtle, non-intrusive |
| Loading states | Skeleton + spinner, restrained |
| Empty states | Icon + clear message + action |
| Responsive | Desktop first; sidebar → drawer below ~1024px |

---

## 3. Component Standards

- All UI built on shadcn/ui primitives (accessible: dialog, drawer, sidebar, dropdown-menu, radio-group, switch, separator, etc.).
- Variant API via `class-variance-authority` + `tailwind-merge` (`cn()`).
- Every page reuses shared components; no independent one-off styling.
- Animation via Motion, restrained and respecting `prefers-reduced-motion`.

---

## 4. Screens to Design (18)

See `docs/design/navigation.md` for the full screen list with routes and purposes.

---

## 5. Accessibility Requirements

- Keyboard navigation on all interactive elements.
- Visible focus indicators (focus-visible ring).
- WCAG AA contrast minimum.
- Screen-reader labels (aria-label/aria-labelledby) on buttons, icons, countdown.
- Accessible dialogs/drawers (focus trap, escape to close, return focus).
- Reduced-motion: Motion animations disabled when `prefers-reduced-motion: reduce`.

---

## 6. Visual QA Checklist (per screen)

- [ ] Desktop layout correct
- [ ] Mobile/tablet layout correct (sidebar → drawer)
- [ ] Sidebar behavior (expand/collapse, active highlight)
- [ ] Question interaction (select, check, navigate)
- [ ] Long questions (wrap, don't break layout)
- [ ] Large diagrams (scale within viewer)
- [ ] PDF sizing (EmbedPDF responsive)
- [ ] Typography consistent with scale
- [ ] Empty states present
- [ ] Loading states present
- [ ] Dark/light (if implemented) consistent
