export type SubjectId = string;

export interface SubjectConfig {
  id: SubjectId;
  name: string;
  shortName: string;
  description: string;
  academicYear: string;
  departmentId: string;
  organizationType: "lecture" | "chapter" | "mixed";
  examSchedule: {
    examDate?: string;
    examTimezone: string;
    midterms: ExamRef[];
    finals: ExamRef[];
  };
  chapters: Chapter[];
  lectures: Lecture[];
  materials: MaterialRef[];
  studyGuides: StudyGuideRef[];
  exams: ExamRef[];
  questionBankVersion: number;
}

export interface Chapter {
  id: string;
  title: string;
  range?: string;
}

export interface Lecture {
  id: string;
  title: string;
  chapterId?: string;
  pdfUrl: string;
  pageCount: number;
}

export interface MaterialRef {
  id: string;
  title: string;
  type: "textbook" | "lecture" | "lab" | "exam" | "reference";
  url: string;
  sourcePage?: number;
  chapterId?: string;
  lectureId?: string;
}

export interface StudyGuideRef {
  id: string;
  title: string;
  chapterId?: string;
  lectureId?: string;
  sectionRange?: string;
  url: string;
  generatedAt: string;
}

export interface ExamRef {
  id: string;
  title: string;
  type: "midterm" | "final" | "mock";
  pdfUrl?: string;
  questionIds: string[];
  durationMinutes: number;
}
