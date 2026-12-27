"use client";

import Dexie, { type Table } from "dexie";

export const DB_VERSION = 1;

export interface ExamSession {
  id: string;
  subjectId: string;
  examRefId: string;
  mode: "practice" | "simulation";
  startedAt: string;
  deadlineAt?: string;
  pausedAt?: string;
  totalPausedMs: number;
  currentQuestionIndex: number;
  questionOrder: string[];
  optionOrderByKey: Record<string, string[]>;
  answers: Record<string, StudentAnswer>;
  status: "in_progress" | "completed" | "abandoned";
}

export interface StudentAnswer {
  questionId: string;
  selectedOptionIds: string[];
  essayText?: string;
  shownAt?: number;
  checkedAt?: number;
  thinkingMs?: number;
  revealed: boolean;
  selfAssessment?: "correct" | "partially_correct" | "incorrect";
}

export interface ExamResult {
  id: string;
  subjectId: string;
  examRefId: string;
  mode: "practice" | "simulation";
  startedAt: string;
  finishedAt: string;
  totalTimeMs: number;
  totalThinkingMs: number;
  score: {
    correct: number;
    incorrect: number;
    unanswered: number;
    marksObtained: number;
    totalMarks: number;
    percent: number;
  };
  questionsSnapshot: unknown[];
  answersSnapshot: Record<string, StudentAnswer>;
  config: unknown;
  generatedExamSpec?: unknown;
}

export interface GeneratedExamSpec {
  id: string;
  subjectId: string;
  seed: number;
  questionCount: number;
  durationMinutes: number;
  distribution: unknown;
  questionIds: string[];
  version: number;
}

export interface SavedQuestion {
  id: string;
  questionId: string;
  subjectId: string;
  savedAt: string;
  notes?: string;
}

export interface StudyProgress {
  id: string;
  subjectId: string;
  chapterId?: string;
  lectureId?: string;
  studyGuideRead: boolean;
  materialsViewed: { materialId: string; lastPage: number }[];
  practiceSessions: string[];
}

export class StudyPlatformDB extends Dexie {
  examSessions!: Table<ExamSession, string>;
  examResults!: Table<ExamResult, string>;
  generatedExams!: Table<GeneratedExamSpec, string>;
  savedQuestions!: Table<SavedQuestion, string>;
  studyProgress!: Table<StudyProgress, string>;

  constructor() {
    super("StudyPlatformDB");
    this.version(DB_VERSION).stores({
      examSessions:
        "id, subjectId, status, startedAt, deadlineAt, currentQuestionIndex",
      examResults: "id, subjectId, examRefId, finishedAt, mode",
      generatedExams: "id, subjectId, seed",
      savedQuestions: "id, subjectId, savedAt",
      studyProgress: "id, subjectId, chapterId, lectureId",
    });
  }
}

export const db = new StudyPlatformDB();
