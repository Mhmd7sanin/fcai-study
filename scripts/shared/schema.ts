/**
 * Canonical content schemas for the QB platform (Zod 4).
 * Used by validation scripts, ingestion tooling and documented in
 * docs/architecture/content-schema.md.
 */
import { z } from "zod";

export const QUESTION_TYPES = ["mcq", "msq", "true_false", "essay"] as const;
export const SOURCE_TYPES = [
  "historical_exam",
  "textbook",
  "lab",
  "lecture",
  "reframed",
  "new",
] as const;
// Chapter ids are per subject and declared in data/subjects/<id>.subject.json
// (CAO: ch1, ch2, ch4, ch5 · OS: ch1, ch2, ch3, ch5, ch6, ch8, ch9).
export const CHAPTER_ID_PATTERN = /^ch[0-9]+$/;

const isoDate = z.string().min(10);

export const OptionSchema = z
  .object({
    id: z.string().min(1),
    text: z.string().min(1),
  })
  .strict();

export const SourceRefSchema = z
  .object({
    type: z.enum(SOURCE_TYPES),
    filename: z.string().min(1).optional(),
    page: z.number().int().positive().optional(),
    examRef: z.string().min(1).optional(),
    examQuestion: z.string().min(1).optional(),
    lectureRef: z.string().min(1).optional(),
    section: z.string().min(1).optional(),
    note: z.string().min(1).optional(),
  })
  .strict();

const baseFields = {
  id: z.string().regex(/^[a-z0-9][a-z0-9-]+$/),
  subjectId: z.string().min(1),
  chapterId: z.string().regex(CHAPTER_ID_PATTERN, "chapterId must look like ch<number>"),
  lectureId: z.string().min(1).optional(),
  sectionId: z.string().min(1).optional(),
  topics: z.array(z.string().min(1)).min(1),
  difficulty: z.enum(["easy", "medium", "hard"]),
  marks: z.number().positive(),
  questionText: z.string().min(10),
  context: z
    .object({
      code: z.string().min(1),
      codeLanguage: z.string().min(1).optional(),
    })
    .strict()
    .optional(),
  explanation: z.string().min(10),
  source: SourceRefSchema,
  concepts: z.array(z.string().min(1)).min(1),
  status: z.enum(["verified", "needs_review"]),
  createdAt: isoDate,
  updatedAt: isoDate,
};

const McqSchema = z
  .object({
    ...baseFields,
    type: z.literal("mcq"),
    options: z.array(OptionSchema).min(2),
    correctOptionIds: z.array(z.string().min(1)).length(1),
  })
  .strict();

const MsqSchema = z
  .object({
    ...baseFields,
    type: z.literal("msq"),
    options: z.array(OptionSchema).min(3),
    correctOptionIds: z.array(z.string().min(1)).min(2),
    optionExplanations: z.record(z.string(), z.string().min(1)),
  })
  .strict();

const TrueFalseSchema = z
  .object({
    ...baseFields,
    type: z.literal("true_false"),
    options: z
      .array(OptionSchema)
      .length(2)
      .refine(
        (opts) =>
          opts[0]?.id === "true" &&
          opts[1]?.id === "false" &&
          opts.every((o) => o.text.length > 0),
        "True/False options must be [{id:'true'}, {id:'false'}]"
      ),
    correctOptionIds: z.array(z.string().min(1)).length(1),
  })
  .strict();

const MarkingStepSchema = z
  .object({
    criterion: z.string().min(1),
    marks: z.number().positive(),
  })
  .strict();

const EssaySchema = z
  .object({
    ...baseFields,
    type: z.literal("essay"),
    modelAnswer: z.string().min(20),
    markingScheme: z.array(MarkingStepSchema).min(1),
    commonMistakes: z.array(z.string().min(1)).min(1),
    timeLimitMinutes: z.number().int().positive().optional(),
  })
  .strict();

export const QuestionSchema = z.discriminatedUnion("type", [
  McqSchema,
  MsqSchema,
  TrueFalseSchema,
  EssaySchema,
]);

export const QuestionBankSchema = z
  .object({
    subjectId: z.string().min(1),
    version: z.number().int().positive(),
    generatedAt: isoDate,
    questions: z.array(QuestionSchema).min(1),
  })
  .strict();

export const ChapterSchema = z
  .object({
    id: z.string().min(1),
    number: z.number().int().positive(),
    title: z.string().min(1),
    range: z.string().min(1),
    sections: z.array(
      z.object({ id: z.string().min(1), title: z.string().min(1) }).strict()
    ),
    excludedSections: z.array(z.string()).optional(),
    // Sections the question bank need not cover (e.g. historical-notes sections).
    coverageExemptSections: z.array(z.string()).optional(),
  })
  .strict();

export const ExamScheduleSchema = z
  .object({
    examDate: z.string().min(10).nullable(),
    examEnd: z.string().min(10).nullable().optional(),
    timezone: z.string().min(1),
    label: z.string().min(1),
    slot: z.string().min(1).optional(),
    source: z.string().min(1),
  })
  .strict();

export const SubjectSchema = z
  .object({
    id: z.string().min(1),
    status: z.enum(["available", "coming-soon"]),
    order: z.number().int().positive(),
    name: z.string().min(1),
    shortName: z.string().min(1),
    courseCode: z.string().min(1).optional(),
    description: z.string().min(1),
    academicYear: z.string().min(1),
    semester: z.string().min(1),
    departmentId: z.string().min(1),
    organizationType: z.enum(["lecture", "chapter", "mixed"]),
    professor: z.string().min(1).optional(),
    icon: z.enum(["cpu", "layers", "book", "terminal", "database", "network"]).optional(),
    accent: z.enum(["navy", "rust", "moss", "gold"]).optional(),
    examSchedule: ExamScheduleSchema,
    syllabus: z
      .object({
        source: z.string().min(1),
        summary: z.string().min(1),
      })
      .strict()
      .optional(),
    chapters: z.array(ChapterSchema),
    lectures: z.array(
      z.object({ id: z.string().min(1), title: z.string().min(1), chapterId: z.string().min(1) }).strict()
    ),
    labs: z.array(z.object({ id: z.string().min(1), title: z.string().min(1) }).strict()),
    questionBankVersion: z.number().int().positive(),
  })
  .strict();

export type QuestionInput = z.infer<typeof QuestionSchema>;
export type QuestionBankInput = z.infer<typeof QuestionBankSchema>;
export type SubjectInput = z.infer<typeof SubjectSchema>;

export const QUESTION_TYPE_LABELS: Record<(typeof QUESTION_TYPES)[number], string> = {
  mcq: "Multiple choice",
  msq: "Select all that apply",
  true_false: "True / False",
  essay: "Written response",
};
