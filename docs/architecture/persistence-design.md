# Persistence Design

**Project:** Professor-Based Exam Preparation & Study Platform  
**Date:** 2026-12-27  
**Status:** Proposed

---

## 1. Primary Store: Dexie + IndexedDB

**Why Dexie (vs reference's localStorage):**
- localStorage: ~5MB quota, no migrations, no bulk ops, no export/import, destroyed on site-data clear.
- Dexie: versioned stores, schema migrations, TypeScript-friendly, observable queries, larger quota, survives refresh.

**localStorage (secondary):** App settings only (theme, sidebar collapsed, first-visit). Never attempts/results/large datasets.

---

## 2. Dexie Schema (v1)

```ts
// core/database/schema.ts
export const DB_VERSION = 1;

const db = new Dexie("StudyPlatform") as Dexie & {
  examSessions: Dexie.Table<ExamSession, string>;
  examResults: Dexie.Table<ExamResult, string>;
  generatedExams: Dexie.Table<GeneratedExamSpec, string>;
  savedQuestions: Dexie.Table<SavedQuestion, string>;
  studyProgress: Dexie.Table<StudyProgress, string>;
};

db.version(1).stores({
  examSessions: "id, subjectId, status, startedAt, deadlineAt",
  examResults: "id, subjectId, examRefId, finishedAt, mode",
  generatedExams: "id, subjectId, seed",
  savedQuestions: "id, subjectId, savedAt",
  studyProgress: "id, subjectId, chapterId, lectureId",
});
```

**Indexes chosen for query patterns:**
- `examSessions` by subjectId + status (resume in-progress exam)
- `examResults` by subjectId + finishedAt (historical review)
- `generatedExams` by seed (deterministic regeneration)
- `savedQuestions` by subjectId (saved list)
- `studyProgress` by subjectId + chapterId/lectureId

---

## 3. Repository Pattern (per feature)

Each feature owns its persistence adapter:

```
persistence/
  {feature}Repository.ts        # Port interface (<60 lines)
  {feature}RepositoryImpl.ts    # Dexie adapter (<100 lines)
```

Example contract:

```ts
// Port
export interface ExamSessionRepository {
  save(session: ExamSession): Promise<void>;
  findById(id: string): Promise<ExamSession | null>;
  findInProgressBySubject(subjectId: string): Promise<ExamSession[]>;
  delete(id: string): Promise<void>;
}

// Dexie impl
export class DexieExamSessionRepository implements ExamSessionRepository {
  async save(session: ExamSession) { await db.examSessions.put(session); }
  ...
}
```

---

## 4. Migrations

Schema version separate from `questionBankVersion`.

| Version | Change |
|---------|--------|
| 1 | Initial: examSessions, examResults, generatedExams, savedQuestions, studyProgress |
| 2 (planned) | Add essay selfAssessment index; add attempt duration fields |

**Migration rule:** Additive only. Never drop a column in the same deploy as code that reads it.

---

## 5. Timing Persistence (critical for exams)

For timed exams, persist the **absolute deadline** (`deadlineAt`), not a countdown counter. On resume:
- `remainingMs = deadlineAt - now`
- Survives refresh, tab suspend, browser restart.

Per-question `thinkingMs` frozen at check/submit. Pause intervals tracked separately and excluded from thinking time.

---

## 6. Immutability of Results

`ExamResult` stores a full snapshot:
- questionsSnapshot (full question copies at attempt time)
- answersSnapshot
- config
- generatedExamSpec (if mock)

This ensures historical results are unchanged when the question bank is updated.

---

## 7. Export / Import

Future-compatible format:

```json
{
  "format": "study-platform-export",
  "version": 1,
  "exportedAt": "2026-...",
  "subjectData": {
    "computer-architecture": {
      "examSessions": [...],
      "examResults": [...],
      "savedQuestions": [...],
      "studyProgress": {...}
    }
  }
}
```

- Export: downloadable JSON (user-triggered).
- Import: file upload → restore into Dexie (version-checked).
- Does NOT include public question bank or PDFs (those are app content, re-downloadable).

---

## 8. Privacy

- No analytics/tracking of individual answers.
- No external transmission.
- No remote storage.
- All data same-origin, browser-only.

---

## 9. Failure Modes

| Failure | Behavior |
|---------|----------|
| Private mode / quota exceeded | Dexie write fails → in-memory fallback; warn user; export still possible |
| Browser clears site data | All student progress lost (documented); export/import is the recovery path |
| Corrupted Dexie DB | Delete & rebuild; questions are public content, re-ingestible |
