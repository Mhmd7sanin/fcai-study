# Persistence Design

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Store:** Dexie 4 over IndexedDB, database name `qb-prep`
**Date:** 2026-12-29
**Status:** Implemented (`web/src/lib/db.ts`, `records.ts`, `attempts.ts`, `backup.ts`)

---

## 1. Why IndexedDB (Dexie), not localStorage

| Requirement | localStorage | Dexie/IndexedDB |
|---|---|---|
| Large attempts, snapshots, timings | 5 MB quota, synchronous | Large quota, async, structured |
| Schema evolution | none | Versioned schema + `.upgrade()` |
| Queries | manual JSON | Indexed queries (`status`, `examId`, `completedAt`, …) |
| Export/import | manual | Full table dumps validated with Zod |
| Survives refresh/restart | yes | yes |

IndexedDB is the store for structured student records. `localStorage` is used
narrowly for study-time counters: independent per-PDF totals and per-subject
totals, which need small synchronous flushes when a page is hidden or unloaded.
These counters are device-local and are not part of IndexedDB backups. A
`settings` table (`key → value`) exists in Dexie for future preferences (not
required today). No remote storage, cookies or accounts.

---

## 2. Schema (Dexie)

```ts
// web/src/lib/db.ts — database "qb-prep"
this.version(1).stores({
  sessions:       "id, subjectId, status, updatedAt, examId",
  results:        "id, subjectId, completedAt, sessionId, examId",
  generatedExams: "id, subjectId, createdAt",
  savedQuestions: "questionId, subjectId, savedAt",
  progress:       "questionId, subjectId, lastPracticedAt",
  settings:       "key",
});

// v2 — migration only (indexes unchanged): every session gets `flagged: {}`.
this.version(2).stores({ /* same indexes */ })
  .upgrade((tx) => tx.table("sessions").toCollection()
    .modify((s) => { if (!s.flagged) s.flagged = {}; }));
```

| Table | Primary key | Indexes | Holds |
|---|---|---|---|
| `sessions` | `id` (`ses-…`) | `subjectId`, `status`, `updatedAt`, `examId` | Live/paused/completed attempts |
| `results` | `id` (`res-…`) | `subjectId`, `completedAt`, `sessionId`, `examId` | Immutable result snapshots |
| `generatedExams` | `id` (`gen-…`) | `subjectId`, `createdAt` | Saved generated mock papers |
| `savedQuestions` | `questionId` | `subjectId`, `savedAt` | Bookmarks (one per question) |
| `progress` | `questionId` | `subjectId`, `lastPracticedAt` | Attempts/correct counts per question |
| `settings` | `key` | — | Reserved key/value preferences |

Record shapes: see `docs/architecture/data-model.md` §3.

### Migration rules

- Schema changes are additive; a column is never dropped in the same release that stops
  reading it.
- Data migrations run in `.upgrade()` and are idempotent (v2 fills `flagged` only if absent).
- `questionBankVersion` (content) is independent of the Dexie schema version; sessions and
  results store `bankVersion` for provenance.
- Tests use `fake-indexeddb` with a fresh database name per test (`QbDatabase` accepts a
  name) so migrations/operations are exercised for real.

---

## 3. Access Layer

All writes go through helpers in `web/src/lib/` rather than raw UI calls:

| Module | Responsibility |
|---|---|
| `db.ts` | `QbDatabase` class, `db` singleton, versions |
| `attempts.ts` | Sessions/results/generated papers/saved/progress CRUD, `submitSession`, `updateEssayAssessment`, `toggleSavedQuestion`, `clearAllData` |
| `session.ts` | Session creation, answer selection, navigation timing, pause/resume, expiry, `completeSession` |
| `session-clock.ts` | Pure timing math (active time, remaining, pause extension) |
| `session-result.ts` | Builds the immutable `ResultRecord` snapshot |
| `grade.ts` | Answer status, partial credit, `summarize`, `timingStats` |
| `backup.ts` | Export/import/validate backups |

---

## 4. Timing Persistence (critical)

- **Simulation deadline is absolute:** `deadlineAt = startedAt + durationMinutes·60_000`.
  On load, remaining = `deadlineAt − now`; refresh, tab suspension and browser restart do not
  change it.
- **Pause:** `status = "paused"`, `pausedAt = now`; countdown frozen. **Resume:** extends
  `deadlineAt` by `now − pausedAt` and accumulates `totalPausedMs`; new per-question segment
  starts at `now`.
- **Per-question time:** `SessionAnswer.timeSpentMs` accumulates completed segments;
  `segmentStartedAt` marks the on-screen question. On rehydrate, any stale segment is closed
  and a fresh one starts at `now` — closed-tab time never counts as thinking time.
- **Expiry:** `isExpired(session, now)` is true when `now >= deadlineAt`; the engine
  auto-submits and flags `autoSubmitted`.
- **Totals:** `totalTimeMs` = active time excluding pauses, capped at the paper duration for
  timed attempts. Practice mode never expires (elapsed timer only).
- **Timer accuracy:** the UI ticks with `useNow(1000)` for display; all math uses
  `Date.now()` and persisted timestamps, so tests drive the clock deterministically.
- **Study-time counters:** per-PDF and per-subject totals are separate local
  counters, not fields in attempt records. Subject totals attribute eligible
  time across subject routes and are not derived by summing PDF or attempt
  timing. See [Subject Study Time](subject-study-time.md) for route attribution
  and foreground/visibility semantics.

---

## 5. Immutability of Results

`completeSession` → `buildResultRecord` copies the full `questions` array and every
`answers` entry (selection, essay text, self-assessment, time spent, flag) into a
`ResultRecord` at submit time. The results page reads only this record.

- Bank edits after submit cannot alter an old result.
- Essay self-assessment (`Full marks` / `Partially correct` / `Incorrect`) updates the
  record's essay status in place; partial credit is 0.5 × marks; the score is derived on
  read by `summarize`.
- `progress` is updated once per question on submit (idempotent via the session's resultId).

---

## 6. Backup / Restore / Erase

`web/src/lib/backup.ts` — format:

```json
{
  "format": "qb-student-backup",
  "formatVersion": 1,
  "exportedAt": "2026-…",
  "app": "FCAI Study",
  "data": {
    "sessions": [], "results": [], "generatedExams": [],
    "savedQuestions": [], "progress": [], "settings": []
  }
}
```

- **Export:** downloads `qb-backup-YYYY-MM-DD.json` (student data only — no bank or PDFs).
- **Import:** file picker → Zod validation (format, version, array shapes) → **Merge**
  (puts records, keeping existing others) or **Replace** (clears tables first). Invalid
  files are rejected with a readable message; nothing is written.
- **Erase everything:** two-step confirmation inside the backup dialog → clears all tables
  and the app's local study-time keys (per-PDF and per-subject).
- All of this happens locally; no upload.

---

## 7. Failure Modes

| Failure | Behaviour |
|---|---|
| IndexedDB unavailable / quota exceeded / private-mode restriction | Writes reject; UI surfaces the error (backup dialog shows the message) and the app keeps working in memory for the current page; export remains the recovery path |
| Browser clears site data | Progress lost by design; documented; export is the backup path |
| Corrupted session record | Engine shows "Attempt not found"/error state with links back; other records unaffected |
| Invalid backup file | Rejected by Zod validation before any write |
| Old backup version | Rejected with format/version error message |
| Content update (`sync`) | Never touches IndexedDB; old results keep their snapshots |

---

## 8. Privacy

- Student records and study-time counters stay in the browser, same-origin,
  per-device.
- No analytics, tracking IDs, or network requests carrying student data;
  study-time counters are local usage durations, not remotely collected
  analytics.
- Clearing site data or using "Erase everything" removes progress immediately.
