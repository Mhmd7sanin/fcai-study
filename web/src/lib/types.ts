export type QuestionType = "mcq" | "msq" | "true_false" | "essay";
export type Difficulty = "easy" | "medium" | "hard";

export interface ExamSchedule {
  examDate: string | null;
  examEnd?: string | null;
  timezone: string;
  label: string;
  slot?: string;
  source: string;
}

export interface Section {
  id: string;
  title: string;
}

export interface Chapter {
  id: string;
  number: number;
  title: string;
  range: string;
  sections: Section[];
  excludedSections?: string[];
}

export interface Lecture {
  id: string;
  title: string;
  chapterId: string;
}

export interface Lab {
  id: string;
  title: string;
}

export interface Subject {
  id: string;
  status: "available" | "coming-soon";
  order: number;
  name: string;
  shortName: string;
  courseCode?: string;
  description: string;
  academicYear: string;
  semester: string;
  departmentId: string;
  organizationType: string;
  professor?: string;
  icon?: "cpu" | "layers" | "book" | "terminal" | "database" | "network";
  accent?: "navy" | "rust" | "moss" | "gold";
  examSchedule: ExamSchedule;
  syllabus?: { source: string; summary: string };
  chapters: Chapter[];
  lectures: Lecture[];
  labs: Lab[];
  questionBankVersion: number;
}

export interface MaterialCategory {
  id: string;
  title: string;
  description: string;
}

export interface Material {
  id: string;
  title: string;
  subtitle?: string;
  category: string;
  kind: "pdf" | "image" | "text";
  code?: string;
  sourceFile?: string;
  url?: string;
  pageCount?: number;
  description?: string;
  /** Lecturer/presenter of this material (e.g. the lecture-slide author). */
  instructor?: string;
  chapterIds?: string[];
  lectureId?: string;
  chapterId?: string;
  examRef?: string;
  text?: string;
}

export interface MaterialsIndex {
  subjectId: string;
  categories: MaterialCategory[];
  materials: Material[];
}

export interface ExamDef {
  id: string;
  title: string;
  group: "midterm" | "final" | "mock";
  dateLabel?: string;
  durationMinutes: number;
  materialId?: string;
  questionIds: string[];
  templateId?: string;
  seed?: number;
  duplicateOf?: string;
  instructions?: string;
  sourceNote?: string;
}

export interface MockSlot {
  topics: string[];
  label: string;
  /** Question kind this slot draws from; defaults to long-form essay. */
  kind?: "essay" | "mcq" | "true_false";
  /** How many questions to draw (objective sections); defaults to 1. */
  count?: number;
}

export interface MockTemplate {
  id: string;
  title: string;
  description: string;
  durationMinutes: number;
  slots: MockSlot[];
}

export interface ExamsIndex {
  subjectId: string;
  bankVersion: number;
  exams: ExamDef[];
  mockTemplates: MockTemplate[];
  /** Per-subject exam-format profile (see data/exams/<id>/index.json). */
  generation?: {
    blueprintSource: string;
    sourceExamIds: string[];
    deviationNote?: string;
    topicVocabulary: string[];
    defaultScopes?: string[];
    countMode?: string;
    notes?: string;
  };
}

export interface StudyGuide {
  id: string;
  title: string;
  chapterId: string;
  sectionRange?: string;
  description?: string;
  generatedAt?: string;
  pdfUrl: string;
  pageCount?: number;
}

export interface StudyGuidesIndex {
  subjectId: string;
  guides: StudyGuide[];
}

export interface QuestionOption {
  id: string;
  text: string;
}

export interface QuestionSource {
  type: string;
  filename?: string;
  page?: number;
  examRef?: string;
  examQuestion?: string;
  lectureRef?: string;
  section?: string;
  note?: string;
}

export interface QuestionBase {
  id: string;
  subjectId: string;
  chapterId: string;
  lectureId?: string;
  sectionId?: string;
  topics: string[];
  difficulty: Difficulty;
  marks: number;
  questionText: string;
  context?: { code: string; codeLanguage?: string };
  explanation: string;
  source: QuestionSource;
  concepts: string[];
  status: string;
  createdAt: string;
  updatedAt: string;
}

export interface McqQuestion extends QuestionBase {
  type: "mcq";
  options: QuestionOption[];
  correctOptionIds: string[];
}

export interface MsqQuestion extends QuestionBase {
  type: "msq";
  options: QuestionOption[];
  correctOptionIds: string[];
  optionExplanations: Record<string, string>;
}

export interface TrueFalseQuestion extends QuestionBase {
  type: "true_false";
  options: QuestionOption[];
  correctOptionIds: string[];
}

export interface EssayQuestion extends QuestionBase {
  type: "essay";
  modelAnswer: string;
  markingScheme: { criterion: string; marks: number }[];
  commonMistakes: string[];
  timeLimitMinutes?: number;
}

export type Question =
  | McqQuestion
  | MsqQuestion
  | TrueFalseQuestion
  | EssayQuestion;

export interface QuestionBank {
  subjectId: string;
  version: number;
  generatedAt: string;
  questions: Question[];
}
