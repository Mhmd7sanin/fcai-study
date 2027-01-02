# Subject Study Time

Subject study time is a separate, per-subject total for time spent using an
identified subject area. It complements the existing per-PDF timers; it is not
calculated by adding PDF or exam-attempt totals together.

## What counts

The subject counter runs while a subject is identified from the current route
and the page is eligible under the visibility and focus/blur events described
below. It covers subject navigation and the subject's materials, study guides,
exam setup, practice, visualizers, attempts, and result review. A visible
attempt screen contributes to the subject total even though its exam timer and
answer timings continue to follow their own rules.

| Route | Subject attribution |
|---|---|
| `/subjects/<id>` and nested routes | The subject identified by `<id>` |
| `/take?session=<id>` | The `subjectId` of the matching session record |
| `/results?resultId=<id>` | The `subjectId` of the matching result record |
| Home and other global routes | No subject; no time is counted |
| `/take` or `/results` with a missing parameter or unavailable record | No subject |

When navigation changes the active subject, the previous subject's elapsed
segment is flushed before the next identified subject is counted. The home page
may display saved totals on its subject cards, but time spent on home does not
increase any subject's total.

## Foreground and visibility behavior

Counting requires both an identified subject and a visible document. The
tracker pauses and flushes on `visibilitychange` to hidden, window `blur`,
`pagehide`, and page-lifecycle `freeze`. It resumes on `focus`, `pageshow`, or
page-lifecycle `resume` only when the document is visible.

This is the existing event-based timer behavior, not strict operating-system
focus detection. It does not gate counting on `document.hasFocus()` and cannot
guarantee detection of every app/window focus transition on every browser or
device. It also has no keyboard/mouse idle detector: foreground-visible time
can count while the student is not actively interacting.

## Storage and clearing

Subject totals use a distinct subject key (for example, `subject:coa`) in the
existing local study-time storage. They stay on the current browser/device and
are not sent to a server or included in backup export/import. When browser
storage is unavailable, the existing in-memory fallback applies for the
current session; that fallback does not survive a reload.

The existing **Erase everything** action clears both subject totals and
per-PDF study-time totals along with the app's stored student records. It
removes only the app's study-time keys from local storage, not unrelated
browser keys.

## How the totals differ

- **Subject total:** one independent total per subject across eligible subject
  routes, including non-PDF navigation and setup, practice, attempts, and
  review.
- **Per-PDF total:** one independent total per document, accumulated only while
  that PDF's timer is eligible. It does not include the surrounding subject
  navigation or other screens.
- **Exam-attempt timing:** attempt duration and per-question timing follow the
  exam engine's own start, pause, resume, and submission semantics.

These are different measures and can cover the same interval. For example,
viewing a PDF during an eligible subject session can advance both its PDF total
and the subject total. Do not add those totals together or use them to derive
one another; the subject counter measures the subject experience, not a sum of
the more specific timers.
