# Data Model

**Project:** Professor-Based Exam Preparation & Study Platform  
**Date:** 2026-12-27  
**Status:** Proposed

---

## 1. Core Design Principles

- **Stable IDs:** All content entities use stable, human-readable IDs (`ch-1`, `lec-01`, `q-mid2026-03`). Never regenerate IDs on re-ingestion.
- **Content versioning separate from student DB versioning:** `questionBankVersion` in subject config; Dexie schema has its own version.
- **No duplication:** Questions stored once; exams reference question IDs. Study guides reference source ranges, not duplicated text.
- **Extensible schema:** Question type system is polymorphic; new types added without breaking existing data.
- **Immutable attempt snapshots:** Finished exams store a full snapshot (questions + answers) so historical results never change when the bank updates.

---

## 2. Content Entities (Authored / Build-Time)

### SubjectConfig
```ts
interface SubjectConfig {
  id: string;                        // computer-architecture
  name: string;
  shortName: string;
  description: string;
  academicYear: string;
  departmentId: string;
  organizationType: "lecture" | "chapter" | "mixed";
  examSchedule: {
    examDate?: string;               // ISO, Africa/Cairo
    examTimezone: string;            // "Africa/Cairo"
    midterms: ExamRef[];
    finals: ExamRef[];
  };
  chapters: Chapter[];
  lectures: Lecture[];
  materials: MaterialRef[];
  studyGuides: StudyGuideRef[];
  exams: ExamRef[];                  // historical exam definitions
  questionBankVersion: number;
}
```

### Chapter / Lecture
```ts
interface Chapter {
  id: string;          // ch-1, ch-2
  title: string;
  range?: string;      // "1.1-1.15" from syllabus
  lectureIds?: string[]; // if mapped to lectures
}

interface Lecture {
  id: string;          // lec-01
  title: string;
  chapterId?: string;
  pdfUrl: string;
  pageCount: number;
}
```

### MaterialRef / StudyGuideRef / ExamRef
```ts
interface MaterialRef {
  id: string;
  title: string;
  type: "textbook" | "lecture" | "lab" | "exam" | "reference";
  url: string;             // public/content/<subject>/originals/...
  sourcePage?: number;
  chapterId?: string;
  lectureId?: string;
}

interface StudyGuideRef {
  id: string;
  title: string;
  chapterId?: string;
  lectureId?: string;
  sectionRange?: string;
  url: string;             // public/content/<subject>/study-guides/...
  generatedAt: string;
  typstSourceUrl: string;
}

interface ExamRef {
  id: string;              // midterm-2026, final-2025
  title: string;
  type: "midterm" | "final";
  pdfUrl: string;
  questionIds: string[];   // references into question bank
  durationMinutes: number; // 60 / 120
}
```

### Question (extensible, base + type-specific)
```ts
type QuestionType = "mcq" | "msq" | "true_false" | "essay";
// future: numerical | code_trace | matching | ordering | diagram

interface QuestionBase {
  id: string;                          // stable
  subjectId: string;
  chapterId?: string;
  lectureId?: string;
  sectionId?: string;
  questionType: QuestionType;
  difficulty: "easy" | "medium" | "hard";
  marks: number;
  questionText: string;                // markdown-supported
  sourceType: "historical_exam" | "textbook_exercise" | "lab" | "lecture_example" | "reframed" | "new";
  sourceFilename: string;
  sourcePage?: number;                 // never fabricated
  historicalExamRef?: string;          // e.g. "midterm-2026"
  relatedConcepts: string[];
  generationStatus: "draft" | "validated" | "superseded";
  validationStatus: "pending" | "passed" | "failed";
  diagramRefs?: string[];              // image/SVG references
  createdAt: string;
  updatedAt: string;
}

interface MCQQuestion extends QuestionBase {
  questionType: "mcq";
  options: { id: string; text: string }[];
  correctOptionId: string;
  explanation: string;
}

interface MSQQuestion extends QuestionBase {
  questionType: "msq";
  options: { id: string; text: string }[];
  correctOptionIds: string[];
  optionExplanations: Record<string, string>; // why each is right/wrong
}

interface TrueFalseQuestion extends QuestionBase {
  questionType: "true_false";
  correctAnswer: boolean;
  explanation: string;
}

interface EssayQuestion extends QuestionBase {
  questionType: "essay";
  modelAnswer: string;
  markingScheme: { step: string; marks: number }[];
  diagramRefs?: string[];
  commonMistakes: string[];
  selfAssessmentOptions: ["correct", "partially_correct", "incorrect"];
}

type Question = MCQQuestion | MSQQuestion | TrueFalseQuestion | EssayQuestion;
```

### Coverage Matrix (build-time artifact)
```ts
interface CoverageRow {
  topicId: string;
  topicTitle: string;
  textbookCovered: boolean;
  lectureCovered: boolean;
  labCovered: boolean;
  questionCount: number;
  conceptsTested: string[];
  fullyCovered: boolean; // all three source types + questions
}
```

---

## 3. Student Data Entities (Local, Dexie)

Versioned Dexie schema. Schema version separate from `questionBankVersion`.

### ExamSession (in-progress)
```ts
interface ExamSession {
  id: string;                          // uuid
  subjectId: string;
  examRefId: string;                   // historical exam or generated-mock id
  mode: "practice" | "simulation";
  startedAt: string;                   // ISO
  deadlineAt?: string;                 // for timed exams (persisted, survives refresh)
  pausedAt?: string;
  totalPausedMs: number;
  currentQuestionIndex: number;
  questionOrder: string[];             // question IDs in display order
  optionOrderByKey: Record<string, string[]>;
  answers: Record<string, StudentAnswer>;
  status: "in_progress" | "completed" | "abandoned";
}

interface StudentAnswer {
  questionId: string;
  selectedOptionIds: string[];         // MCQ: [1]; MSQ: [1,3]; T/F: ["true"]; essay: null
  essayText?: string;
  shownAt?: number;                    // epoch ms
  checkedAt?: number;
  thinkingMs?: number;                 // frozen at check
  revealed: boolean;
  selfAssessment?: "correct" | "partially_correct" | "incorrect"; // essay only
}
```

### ExamResult (completed, immutable snapshot)
```ts
interface ExamResult {
  id: string;
  subjectId: string;
  examRefId: string;
  mode: "practice" | "simulation";
  startedAt: string;
  finishedAt: string;
  totalTimeMs: number;
  totalThinkingMs: number;
  score: { correct: number; incorrect: number; unanswered: number; marksObtained: number; totalMarks: number; percent: number };
  questionsSnapshot: Question[];       // full question copies at time of attempt
  answersSnapshot: Record<string, StudentAnswer>;
  config: ExamSessionConfig;
  generatedExamSpec?: GeneratedExamSpec; // if mock
}
```

### GeneratedExamSpec
```ts
interface GeneratedExamSpec {
  id: string;
  seed: number;
  questionCount: number;
  durationMinutes: number;
  distribution: { chapterId?: string; lectureId?: string; typeCounts: Record<QuestionType, number> };
  questionIds: string[];               // selected, in order
  version: number;                     // generator version
}
```

### Bookmark / SavedQuestion
```ts
interface SavedQuestion {
  questionId: string;
  subjectId: string;
  savedAt: string;
  notes?: string;
}
```

### StudyProgress
```ts
interface StudyProgress {
  subjectId: string;
  chapterId?: string;
  lectureId?: string;
  studyGuideRead: boolean;
  materialsViewed: { materialId: string; lastPage: number }[];
  practiceSessions: string[];          // exam session ids
}
```

### Settings (localStorage, not Dexie)
```ts
interface AppSettings {
  theme: "light" | "dark" | "system";
  sidebarCollapsed: boolean;
  firstVisit: boolean;
}
```

---

## 4. Dexie Schema & Migrations

```ts
// core/database/schema.ts
export const DB_VERSION = 1;

stores: {
  examSessions: "id, subjectId, status, startedAt";
  examResults: "id, subjectId, examRefId, finishedAt";
  generatedExams: "id, subjectId, seed";
  savedQuestions: "id, subjectId, savedAt";
  studyProgress: "id, subjectId";
}

// Migration v1 -> v2 example (future):
// add index on examResults.mode; add essay selfAssessment field
```

**Migration rule:** Each feature's migration adds only its own tables/indexes. Never drop a column in the same deploy as code that reads it.

---

## 5. Validation Schemas (Zod)

All content entities validated at ingestion time via Zod. Example:

```ts
import { z } from "zod";

export const QuestionBaseSchema = z.object({
  id: z.string().min(1),
  subjectId: z.string().min(1),
  questionType: z.enum(["mcq","msq","true_false","essay"]),
  difficulty: z.enum(["easy","medium","hard"]),
  marks: z.number().int().positive(),
  sourceType: z.enum(["historical_exam","textbook_exercise","lab","lecture_example","reframed","new"]),
  sourceFilename: z.string().min(1),
  sourcePage: z.number().int().positive().optional(),
  ...
});
```

Invalid content is **rejected** at ingestion, not silently skipped. Content-validation tests run in CI.

---

## 6. ER Diagram (textual)

```
SubjectConfig
   ├── chapters (1:N)
   ├── lectures (1:N)
   ├── materials (1:N)
   ├── studyGuides (1:N)
   └── exams (1:N)

Chapter      1:N  Question (chapterId)
Lecture      1:N  Question (lectureId)
Exam         1:N  Question (via examRef.questionIds)
Question     1:1  QuestionType-specific fields

ExamSession  1:N  StudentAnswer
ExamResult   1:N  (embedded answersSnapshot + questionsSnapshot)
GeneratedExamSpec 1:N  (references questionIds)

Student    (none — no accounts; all student data scoped to browser)
```

---

## 7. What Is NOT Stored

- No user accounts, profiles, or credentials.
- No PII.
- No analytics events.
- No remote sync payloads.
- No question bank inside student DB (questions are public app content; only references/attempts stored locally).
