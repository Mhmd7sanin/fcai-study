# Navigation & Screen Specifications

**Project:** Professor-Based Exam Preparation & Study Platform  
**Date:** 2026-12-27  
**Status:** Proposed

---

## 1. Home Page — Subject Selection (`/`)

Not a dashboard. No analytics cards. Clean subject grid.

**Cards (initial):**
- Computer Architecture and Organization — available
- Operating Systems — "Coming soon" (disabled until authorized)

**Each subject card:**
- Subject name
- Short description
- Subject identity/icon
- Relevant visual styling
- Final examination countdown or date (Cairo timezone)
- Navigation into subject workspace

**Future subjects:** Added via `data/subjects/<id>.subject.json` config only — no new page code.

---

## 2. Subject Workspace (`/subjects/[id]/`)

Each subject has persistent sidebar navigation.

### Top of sidebar: Exam countdown
- Cairo timezone (`Africa/Cairo`)
- Based on actual examination schedule from subject config
- Updates automatically (1-second tick)
- States: upcoming (countdown), ongoing ("Exam in progress"), finished ("Exam finished")
- Missing date handled gracefully (shows "No exam date set")

### Sidebar structure

**Study**
- Original Materials
- Visual Study Guides

**Exams** (expandable groups)
- Midterms → Midterm 1, Midterm 2, … (loaded from config)
- Finals → Final 2024, Final 2025, …
- Mocks → Generated Mock 001, Generated Mock 002, … (label "Mocks", short)

**Practice**
- By Chapter or Lecture
- Saved Questions

Examinations loaded from subject's content configuration — not hardcoded.

---

## 3. Nested Examination Navigation

Midterms / Finals / Mocks are expandable accordion groups. When expanded, display available examinations from config.

Example (illustrative only, not hardcoded):
```
Midterms
  └─ Midterm 2026 (part 1)
  └─ Midterm 2026 (part 2)

Finals
  └─ Final 2025
  └─ Final 2016

Mocks
  └─ Generated Mock (seed 48291)
  └─ Chapter 4 Practice Exam
```

---

## 4. Chapter / Lecture Organization

Organization type determined by actual content:
- Computer Architecture: **lecture-based** (11 verified lectures). Practice and study guides organized by lectures.
- Model supports both chapters and lectures (`organizationType` field).
- No artificial lecture structures created.

---

## 5. Screen Specifications (18 screens)

| # | Screen | Route | Purpose |
|---|---|---|---|
| 1 | Home subject selection | `/` | Subject grid |
| 2 | Subject workspace | `/subjects/[id]/` | Sidebar + content |
| 3 | Expanded subject sidebar | (overlay/drawer) | Study / Exams / Practice groups |
| 4 | Original Materials index | `/subjects/[id]/materials` | List of original PDFs |
| 5 | Original PDF viewer | `/subjects/[id]/materials/[pdf]` | EmbedPDF viewer, `?page=N` |
| 6 | Visual Study Guides index | `/subjects/[id]/study-guides` | List of generated PDFs |
| 7 | Generated PDF viewer | `/subjects/[id]/study-guides/[pdf]` | EmbedPDF viewer |
| 8 | Midterms list | `/subjects/[id]/exams/midterms` | Expandable group |
| 9 | Finals list | `/subjects/[id]/exams/finals` | Expandable group |
| 10 | Mocks list | `/subjects/[id]/exams/mocks` | Expandable group |
| 11 | Exam setup | `/subjects/[id]/exam/[id]` | Name, type, count, duration, modes, Start |
| 12 | Practice question | `/subjects/[id]/take/[id]` | One-at-a-time, check answer |
| 13 | Exam simulation question | `/subjects/[id]/take/[id]` | One-at-a-time, no reveal, submit |
| 14 | Essay question | `/subjects/[id]/take/[id]` | Writing workspace, reveal solution |
| 15 | Results page | `/subjects/[id]/results/[id]` | Summary + timing + breakdown |
| 16 | Question review | (within results) | Per-question correct/incorrect/unanswered |
| 17 | Chapter/lecture practice selection | `/subjects/[id]/practice` | Pick scope, start practice |
| 18 | Saved questions | `/subjects/[id]/saved` | Bookmarked questions |

---

## 6. Responsive Behavior

- Desktop: primary target. Persistent sidebar always visible.
- Tablet/Mobile: sidebar converts to drawer / compact navigation. Exam interface must not become cramped.

---

## 7. Accessibility

- Keyboard navigation throughout
- Visible focus indicators
- Appropriate contrast
- Screen-reader labels on all interactive elements
- Accessible dialogs/drawers
- Reduced-motion preference respected (Motion animations disabled)
