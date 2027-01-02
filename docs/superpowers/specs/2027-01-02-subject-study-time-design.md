# Subject Study Time — Design

**Status:** Approved by owner — implemented and verified  
**Date:** 2027-01-02

## Intent

Show how much focused, foreground time the student has spent in each subject
across the whole app—not only inside PDFs. This gives the student a useful
subject-level progress signal while preserving the existing per-PDF timers.

## Goals

- Accumulate one separate total per subject while the student is using any
  subject screen, including navigation, PDF reading, exam setup, practice,
  visualizers, attempts, and result review.
- Show the total on both the home-page subject card and the subject landing
  page.
- Match the existing PDF timer’s foreground behavior: count while the site is
  visible, pause on tab/page hide, window blur, page lifecycle freeze, and
  resume on return/focus.
- Persist locally across reloads/restarts, flush on pause/route changes, and
  clear with the existing “erase all” action.
- Keep subject totals separate from per-PDF totals and attempt timing.

## Non-goals

- Counting the home page, because it has no unambiguous subject attribution.
- Counting only keyboard/mouse interaction or adding an idle timeout. The
  existing PDF timer counts foreground-visible time without an idle detector.
- Backfilling subject time by summing PDF totals; this would omit navigation
  and exam time and could double-count overlapping sessions.
- Syncing totals to a server or including them in backups. Existing PDF study
  time is device-local and excluded from backups.
- Changing exam attempt timers or their pause/submission semantics.

## Approaches

1. **One route-aware root tracker — selected.** A small client tracker mounted
   once at the app root resolves the active subject from the current route.
   For the top-level `/take` and `/results` routes, it resolves the subject
   from the session/result in IndexedDB. It runs one subject-keyed timer and
   flushes when the active subject changes. This covers the whole experience
   and avoids parallel per-page timers.
2. **Add subject accumulation to PDF and page-local timers.** This would miss
   routes without an existing timer and risks double-counting when components
   overlap or remount. It does not fit the whole-subject requirement.
3. **Sum PDF and attempt totals.** This omits navigation/setup time and mixes
   overlapping measures, so it cannot represent total time spent in a subject.

The selected approach reuses the existing local timer/storage conventions,
but stores a distinct subject total. It does not modify the per-document
totals.

## Current behavior and constraints

- `web/src/features/viewer/use-study-timer.ts` is the PDF timer. It starts when
  the document is visible, pauses on visibility hide, `blur`, `pagehide`, and
  lifecycle `freeze`, and resumes on focus/pageshow/resume when visible. It
  has no idle detection.
- The existing hook does not require `document.hasFocus()` at initial
  mount/resume. It uses visibility plus blur/focus events because
  `hasFocus()` can be unreliable on mobile and restore paths. The subject
  tracker should use the same behavior rather than silently introduce a
  different gate.
- `web/src/lib/study-time.ts` stores versioned localStorage totals and
  `clearAllStudySeconds()` is already called by the app’s erase-all path.
- The root layout currently has no client tracking provider. Subject pages
  each render `SubjectShell`; that is not a reliable cross-route boundary.
- `/subjects/<id>/...` routes identify their subject directly. `/take` and
  `/results` are top-level routes; their session/result records carry
  `subjectId` in IndexedDB.
- Home `SubjectCard` and the subject landing page are separate rendering
  surfaces. Their totals must read storage client-side after mount to avoid
  server/client hydration mismatches.

## Proposed design

### Tracker and route attribution

Add one client tracker at the root app boundary. It follows client-side route
changes and determines the active subject:

- `/subjects/<id>` and any nested route: use `<id>`.
- `/take?session=<id>`: load the `ExamSession` from IndexedDB and use its
  `subjectId`.
- `/results?resultId=<id>`: load the `ResultRecord` and use its `subjectId`.
- Home, global library, unknown/malformed IDs, and routes whose attempt record
  cannot be resolved: no subject timer.

The root tracker owns exactly one timer at a time. Changing subjects flushes
the old subject total and starts the new one if the page is eligible. Avoid
mounting another subject timer in `SubjectShell` or individual routes.

### Eligibility and timing

Use the same event-based eligibility as the existing PDF timer:

- Start when the active subject is known and the document is visible.
- Pause and flush on `visibilitychange` to hidden, window `blur`, `pagehide`,
  and lifecycle `freeze`.
- Resume on `focus`, `pageshow`, or lifecycle `resume` only while visible.
- Do not add keyboard/mouse idle detection.

This mirrors the current PDF timer, including its documented limitation that
foreground state is inferred from visibility and focus/blur events rather
than a strict `document.hasFocus()` gate.

### Persistence and display

Store a separate key per subject using the existing versioned study-time
storage and persistence approach, with an unambiguous key such as
`subject:<subjectId>`. Do not reuse the PDF material/guide keys and do not
derive the subject total from them. Keep existing per-PDF totals unchanged.

Reuse the existing clock formatter. Add a small client-side subject-time
display that:

- Reads the saved total after mount (so static rendering is hydration-safe).
- Refreshes when the tracker flushes, when the tab returns/focuses, and on
  cross-tab storage updates.
- Shows a concise label such as **Time in subject · 1:24:36**.
- Shows `0:00` (or an equivalent quiet empty state) for a subject not yet
  visited; never imply that zero means a failed load.

Place the display on available subject cards at home and on the subject
landing page. Keep it secondary to the subject title and preserve card layout.

### Clear-all behavior and data safety

Extend the existing clear-all function so subject totals are erased together
with PDF totals. Do not change backup format or database schema. Treat malformed
storage values as zero and preserve the existing in-memory fallback behavior
when localStorage is unavailable.

### Tests

- Timer unit tests: start/accumulate/flush, hide and blur pause, focus/pageshow
  resume, route/subject key changes, unmount flush, and no counting on home or
  unresolved attempt/result routes.
- Route attribution tests: nested subject routes, `/take` session lookup, and
  `/results` record lookup.
- Display tests: hydration-safe initial state, saved time formatting, same-tab
  timer updates, and cross-tab updates.
- Clear-all test: subject and per-PDF totals are both removed without deleting
  unrelated localStorage values.
- E2E coverage: time advances on a subject route, pauses while the browser tab
  is hidden or blurred, includes a resolved attempt/review route, and appears
  on the subject landing and home card after returning.

## Acceptance criteria

1. Time increments only for an identified subject while the site is visible
   and not blurred, using the existing PDF timer’s event semantics.
2. Time is accumulated across subject navigation, PDF viewing, exam/practice,
   attempts, and review, including top-level `/take` and `/results`.
3. Subject totals are separate from per-PDF and attempt totals and persist
   locally across reloads.
4. Home and subject landing UI show each available subject’s saved total.
5. Returning from a backgrounded/blurred state resumes from the persisted
   total without counting the paused interval.
6. Erase-all clears subject and PDF study-time keys; no server or backup
   behavior changes.
7. Existing per-PDF timer behavior and tests remain intact.

## Implementation calls left to the builder

- Choose the least invasive root client component / route-observation API
  consistent with the installed Next.js version and static export.
- Choose a small same-tab notification mechanism so the subject display can
  refresh without adding a continuously polling component.
- Choose a clear pending state while `/take` or `/results` records load.
- Make storage merges non-decreasing and consistent with the existing
  localStorage implementation; exact aggregation across simultaneous
  foreground windows is not required by the current product behavior.
