# Content Schema (Zod)

**Project:** Professor-Based Exam Preparation & Study Platform  
**Date:** 2026-12-27  
**Status:** Proposed

---

## 1. Schema Philosophy

- All content entities validated at ingestion via Zod.
- Invalid content is rejected, not silently skipped.
- Types inferred from schemas (`z.infer<typeof Schema>`).
- Question schema is polymorphic by `questionType`.
- Content versioning (`questionBankVersion`) separate from Dexie schema version.

---

## 2. SubjectConfig Schema

```ts
export const SubjectConfigSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  shortName: z.string().min(1).max(10),
  description: z.string().min(1),
  academicYear: z.string().min(1),
  departmentId: z.string().min(1),
  organizationType: z.enum(["lecture", "chapter", "mixed"]),
  examSchedule: z.object({
    examDate: z.string().datetime().optional(),
    examTimezone: z.string().default("Africa/Cairo"),
    midterms: z.array(ExamRefSchema),
    finals: z.array(ExamRefSchema),
  }),
  chapters: z.array(ChapterSchema),
  lectures: z.array(LectureSchema),
  materials: z.array(MaterialRefSchema),
  studyGuides: z.array(StudyGuideRefSchema),
  exams: z.array(ExamRefSchema),
  questionBankVersion: z.number().int().positive(),
});
```

---

## 3. Question Schemas (polymorphic)

```ts
export const QuestionBaseSchema = z.object({
  id: z.string().min(1),
  subjectId: z.string().min(1),
  chapterId: z.string().optional(),
  lectureId: z.string().optional(),
  sectionId: z.string().optional(),
  questionType: z.enum(["mcq", "msq", "true_false", "essay"]),
  difficulty: z.enum(["easy", "medium", "hard"]),
  marks: z.number().int().positive(),
  questionText: z.string().min(1),
  sourceType: z.enum([
    "historical_exam", "textbook_exercise", "lab", "lecture_example", "reframed", "new"
  ]),
  sourceFilename: z.string().min(1),
  sourcePage: z.number().int().positive().optional(),
  historicalExamRef: z.string().optional(),
  relatedConcepts: z.array(z.string()).default([]),
  generationStatus: z.enum(["draft", "validated", "superseded"]).default("draft"),
  validationStatus: z.enum(["pending", "passed", "failed"]).default("pending"),
  diagramRefs: z.array(z.string()).default([]),
  createdAt: z.string().datetime(),
  updatedAt: z.string().datetime(),
});

export const MCQSchema = QuestionBaseSchema.extend({
  questionType: z.literal("mcq"),
  options: z.array(z.object({ id: z.string(), text: z.string() })).min(2),
  correctOptionId: z.string(),
  explanation: z.string().min(1),
});

export const MSQSchema = QuestionBaseSchema.extend({
  questionType: z.literal("msq"),
  options: z.array(z.object({ id: z.string(), text: z.string() })).min(2),
  correctOptionIds: z.array(z.string()).min(1),
  optionExplanations: z.record(z.string()),
});

export const TrueFalseSchema = QuestionBaseSchema.extend({
  questionType: z.literal("true_false"),
  correctAnswer: z.boolean(),
  explanation: z.string().min(1),
});

export const EssaySchema = QuestionBaseSchema.extend({
  questionType: z.literal("essay"),
  modelAnswer: z.string().min(1),
  markingScheme: z.array(z.object({ step: z.string(), marks: z.number() })),
  commonMistakes: z.array(z.string()).default([]),
  selfAssessmentOptions: z.enum(["correct", "partially_correct", "incorrect"]).array(),
});

export const QuestionSchema = z.discriminatedUnion("questionType", [
  MCQSchema, MSQSchema, TrueFalseSchema, EssaySchema,
]);
```

---

## 4. ExamRef Schema

```ts
export const ExamRefSchema = z.object({
  id: z.string().min(1),
  title: z.string().min(1),
  type: z.enum(["midterm", "final", "mock"]),
  pdfUrl: z.string().url().optional(),
  questionIds: z.array(z.string()),
  durationMinutes: z.number().int().positive(),
});
```

---

## 5. Student Data Schemas (Dexie + Zod)

Student data validated on read/write to Dexie.

```ts
export const ExamSessionSchema = z.object({
  id: z.string().uuid(),
  subjectId: z.string().min(1),
  examRefId: z.string().min(1),
  mode: z.enum(["practice", "simulation"]),
  startedAt: z.string().datetime(),
  deadlineAt: z.string().datetime().optional(),
  currentQuestionIndex: z.number().int().nonnegative(),
  status: z.enum(["in_progress", "completed", "abandoned"]),
});
```

---

## 6. Validation Rules (CI gate)

| Rule | Implementation |
|---|---|
| Every question has sourceFilename | Zod `.min(1)` |
| sourcePage never fabricated | Optional; audit script flags missing-page historical questions |
| No duplicate question IDs | Unique constraint check in validation script |
| Chapter/section within syllabus bounds | Check against syllabus ranges per subject |
| questionBankVersion incremented on bank change | Semantic version check |
| All required fields present | Zod `.strict()` on content entities |
