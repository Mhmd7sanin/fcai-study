import type { Question } from "./types";
import type { SelfAssessment } from "./grade";

export type SessionStatus = "active" | "paused" | "completed";
export type SessionMode = "practice" | "simulation";
export type SessionOrigin = "historical" | "mock" | "generated" | "practice";
export type ExamKind = "midterm" | "final" | "mock" | "practice";
export type ScopeKind = "full" | "chapter" | "lecture";

/** Per-question state inside a live exam session. */
export interface SessionAnswer {
  selectedOptionIds: string[];
  essayText?: string;
  /** Essay self-assessment (practice mode grades it immediately). */
  selfAssessment?: SelfAssessment;
  /** Objective answer checked in practice mode (locks the selection). */
  checked?: boolean;
  /** Essay model answer revealed in practice mode. */
  revealed?: boolean;
  /** Accumulated answering time for this question (ms), excluding the open segment. */
  timeSpentMs: number;
  /** Start of the currently open timing segment, if this question is on screen. */
  segmentStartedAt?: number;
}

export interface ExamSession {
  id: string;
  subjectId: string;
  subjectName: string;
  /** Historical exam id or predefined mock id. Undefined for generated/practice sessions. */
  examId?: string;
  origin: SessionOrigin;
  mode: SessionMode;
  examType: ExamKind;
  title: string;
  instructions?: string;
  questionIds: string[];
  answers: Record<string, SessionAnswer>;
  currentIndex: number;
  flagged: Record<string, boolean>;
  status: SessionStatus;
  startedAt: number;
  updatedAt: number;
  /** Simulation only. */
  durationMinutes?: number;
  deadlineAt?: number;
  pausedAt?: number;
  totalPausedMs: number;
  completedAt?: number;
  resultId?: string;
  /** Generated paper provenance. */
  seed?: number;
  templateId?: string;
  bankVersion?: number;
  scope?: string;
}

export interface ResultAnswer {
  questionId: string;
  selectedOptionIds: string[];
  essayText?: string;
  selfAssessment?: SelfAssessment;
  timeSpentMs: number;
  flagged?: boolean;
}

/** Immutable snapshot of a completed attempt (question content included). */
export interface ResultRecord {
  id: string;
  sessionId: string;
  subjectId: string;
  examId?: string;
  origin: SessionOrigin;
  mode: SessionMode;
  title: string;
  examType: ExamKind;
  startedAt: number;
  completedAt: number;
  /** Active time from start to submit (pauses excluded; capped at the paper duration when timed). */
  totalTimeMs: number;
  pausedMs: number;
  timed: boolean;
  durationMinutes?: number;
  autoSubmitted?: boolean;
  questions: Question[];
  answers: Record<string, ResultAnswer>;
  seed?: number;
  templateId?: string;
  bankVersion?: number;
}

export interface GeneratedExamRecord {
  id: string;
  subjectId: string;
  templateId: string;
  templateTitle: string;
  seed: number;
  bankVersion: number;
  scopeKind: ScopeKind;
  scopeId?: string;
  scopeLabel: string;
  questionIds: string[];
  durationMinutes: number;
  createdAt: number;
}

export interface SavedQuestionRecord {
  questionId: string;
  subjectId: string;
  savedAt: number;
  note?: string;
}

export interface StudyProgressRecord {
  questionId: string;
  subjectId: string;
  attempts: number;
  correct: number;
  lastStatus: string;
  lastPracticedAt: number;
}

export interface SettingRecord {
  key: string;
  value: string;
}
