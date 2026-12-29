import { content } from "@/content";
import type {
  ExamsIndex,
  MaterialsIndex,
  Question,
  QuestionBank,
  StudyGuidesIndex,
  Subject,
} from "./types";

const registry = content as unknown as {
  subjects: Subject[];
  materials: Record<string, MaterialsIndex | null>;
  exams: Record<string, ExamsIndex | null>;
  guides: Record<string, StudyGuidesIndex | null>;
  banks: Record<string, QuestionBank | null>;
};

export function getSubjects(): Subject[] {
  return [...registry.subjects].sort((a, b) => a.order - b.order);
}

export function getSubject(id: string): Subject | null {
  return registry.subjects.find((s) => s.id === id) ?? null;
}

export function getAvailableSubjectIds(): string[] {
  return getSubjects()
    .filter((s) => s.status === "available")
    .map((s) => s.id);
}

export function getMaterialsIndex(id: string): MaterialsIndex | null {
  return registry.materials[id] ?? null;
}

export function getExamsIndex(id: string): ExamsIndex | null {
  return registry.exams[id] ?? null;
}

export function getGuidesIndex(id: string): StudyGuidesIndex | null {
  return registry.guides[id] ?? null;
}

export function getBank(id: string): QuestionBank | null {
  return registry.banks[id] ?? null;
}

/** Questions of a subject in stable bank order. */
export function getQuestions(id: string): Question[] {
  return getBank(id)?.questions ?? [];
}

export function getQuestionMap(questions: Question[]): Map<string, Question> {
  return new Map(questions.map((q) => [q.id, q]));
}

/** Questions in the given id order; unknown ids are dropped. */
export function orderQuestions(questions: Question[], ids: string[]): Question[] {
  const map = new Map(questions.map((q) => [q.id, q]));
  return ids.map((id) => map.get(id)).filter((q): q is Question => Boolean(q));
}

export function questionsForChapter(
  questions: Question[],
  chapterId: string
): Question[] {
  return questions.filter((q) => q.chapterId === chapterId);
}

export function questionsForLecture(
  questions: Question[],
  lectureId: string
): Question[] {
  return questions.filter((q) => q.lectureId === lectureId);
}

export function totalMarks(questions: Question[]): number {
  return Math.round(questions.reduce((sum, q) => sum + q.marks, 0) * 100) / 100;
}

export function chapterTitle(subject: Subject, chapterId: string): string {
  return subject.chapters.find((c) => c.id === chapterId)?.title ?? chapterId;
}

export function chapterRange(subject: Subject, chapterId: string): string {
  return subject.chapters.find((c) => c.id === chapterId)?.range ?? "";
}

export function lectureTitle(subject: Subject, lectureId: string): string {
  return subject.lectures.find((l) => l.id === lectureId)?.title ?? lectureId;
}
