import Dexie, { type Table } from "dexie";
import type {
  ExamSession,
  GeneratedExamRecord,
  ResultRecord,
  SavedQuestionRecord,
  SettingRecord,
  StudyProgressRecord,
} from "./records";

/**
 * Local-only student database (IndexedDB via Dexie).
 * Nothing here ever leaves the browser.
 */
export class QbDatabase extends Dexie {
  sessions!: Table<ExamSession, string>;
  results!: Table<ResultRecord, string>;
  generatedExams!: Table<GeneratedExamRecord, string>;
  savedQuestions!: Table<SavedQuestionRecord, string>;
  progress!: Table<StudyProgressRecord, string>;
  settings!: Table<SettingRecord, string>;

  constructor(name = "qb-prep") {
    super(name);

    // v1 — initial schema.
    this.version(1).stores({
      sessions: "id, subjectId, status, updatedAt, examId",
      results: "id, subjectId, completedAt, sessionId, examId",
      generatedExams: "id, subjectId, createdAt",
      savedQuestions: "questionId, subjectId, savedAt",
      progress: "questionId, subjectId, lastPracticedAt",
      settings: "key",
    });

    // v2 — data migration only (indexes unchanged): every session gets a
    // `flagged` map for review-marked questions. Existing progress is kept.
    this.version(2)
      .stores({
        sessions: "id, subjectId, status, updatedAt, examId",
        results: "id, subjectId, completedAt, sessionId, examId",
        generatedExams: "id, subjectId, createdAt",
        savedQuestions: "questionId, subjectId, savedAt",
        progress: "questionId, subjectId, lastPracticedAt",
        settings: "key",
      })
      .upgrade((tx) =>
        tx
          .table("sessions")
          .toCollection()
          .modify((s: ExamSession) => {
            if (!s.flagged) s.flagged = {};
          })
      );
  }
}

export const db = new QbDatabase();
