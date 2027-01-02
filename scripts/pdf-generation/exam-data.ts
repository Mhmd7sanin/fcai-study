import fs from "node:fs";
import path from "node:path";
import { z } from "zod";
import { QuestionBankSchema, SubjectSchema, type QuestionInput, type SubjectInput } from "../shared/schema";
import { generateMockPaper } from "../../web/src/lib/mocks";
import type { Question, MockTemplate } from "../../web/src/lib/types";

export const GENERATOR_VERSION = "1.0.0";

const ExamRecordSchema = z
  .object({
    id: z.string().min(1),
    title: z.string().min(1),
    group: z.string().min(1),
    dateLabel: z.string().optional(),
    durationMinutes: z.number().positive(),
    materialId: z.string().optional(),
    questionIds: z.array(z.string()),
    templateId: z.string().optional(),
    seed: z.number().int().optional(),
    duplicateOf: z.string().optional(),
    instructions: z.string().optional(),
    sourceNote: z.string().optional(),
  })
  .passthrough();

const MockTemplateSchema = z
  .object({
    id: z.string().min(1),
    title: z.string().min(1),
    description: z.string().min(1),
    durationMinutes: z.number().positive(),
    slots: z.array(
      z
        .object({
          topics: z.array(z.string().min(1)).min(1),
          label: z.string().min(1),
          kind: z.enum(["essay", "mcq", "true_false"]).optional(),
          count: z.number().int().positive().optional(),
        })
        .passthrough()
    ),
  })
  .passthrough();

const ExamIndexSchema = z
  .object({
    subjectId: z.string().min(1),
    bankVersion: z.number().int().positive(),
    exams: z.array(ExamRecordSchema),
    mockTemplates: z.array(MockTemplateSchema),
  })
  .passthrough();

export type ExamRecord = z.infer<typeof ExamRecordSchema>;
export type ExamIndex = z.infer<typeof ExamIndexSchema>;

export interface ResolvedExam {
  subject: SubjectInput;
  exam: ExamRecord;
  bankVersion: number;
  mockTemplate: z.infer<typeof MockTemplateSchema> | null;
  questionIds: string[];
  questions: QuestionInput[];
  sourceExam: unknown;
  sourceTemplate?: unknown;
}

function readJson(filePath: string): unknown {
  try {
    return JSON.parse(fs.readFileSync(filePath, "utf8"));
  } catch (error) {
    throw new Error(`Could not read JSON file ${filePath}: ${error instanceof Error ? error.message : String(error)}`);
  }
}

function questionIdsForExam(
  index: ExamIndex,
  exam: ExamRecord,
  bankQuestions: QuestionInput[]
): { questionIds: string[]; mockTemplate: z.infer<typeof MockTemplateSchema> | null } {
  if (exam.group !== "mock") return { questionIds: [...exam.questionIds], mockTemplate: null };
  if (!exam.templateId || exam.seed == null) {
    throw new Error(`Fixed mock ${exam.id} must have both templateId and seed.`);
  }
  if (exam.questionIds.length !== 0) {
    throw new Error(`Fixed mock ${exam.id} must keep questionIds empty; the indexed seed is authoritative.`);
  }
  const template = index.mockTemplates.find((candidate) => candidate.id === exam.templateId);
  if (!template) throw new Error(`Fixed mock ${exam.id} references missing template ${exam.templateId}.`);

  // This is the same selector used by the app's mock routes. Keep it as the
  // single source of truth so generated PDFs cannot drift from in-site mocks.
  const paper = generateMockPaper(
    template as unknown as MockTemplate,
    bankQuestions as unknown as Question[],
    { kind: "full" },
    exam.seed
  );
  if (paper.missingSlots > 0) {
    throw new Error(`Fixed mock ${exam.id} has ${paper.missingSlots} empty template slot(s).`);
  }
  return { questionIds: paper.questionIds, mockTemplate: template };
}

export function loadResolvedExams(root: string): ResolvedExam[] {
  const subjectsDirectory = path.join(root, "data", "subjects");
  const subjectFiles = fs
    .readdirSync(subjectsDirectory)
    .filter((file) => file.endsWith(".subject.json"))
    .sort((a, b) => a.localeCompare(b));
  const resolved: ResolvedExam[] = [];

  for (const filename of subjectFiles) {
    const subjectPath = path.join(subjectsDirectory, filename);
    const subject = SubjectSchema.parse(readJson(subjectPath));
    if (subject.status !== "available") continue;

    const indexPath = path.join(root, "data", "exams", subject.id, "index.json");
    if (!fs.existsSync(indexPath)) continue;
    const rawIndex = readJson(indexPath);
    const index = ExamIndexSchema.parse(rawIndex);
    const rawIndexRecord = rawIndex as {
      exams?: Array<Record<string, unknown>>;
      mockTemplates?: Array<Record<string, unknown>>;
    };
    const rawExamById = new Map(
      (rawIndexRecord.exams ?? []).map((exam) => [String(exam.id ?? ""), exam])
    );
    const rawTemplateById = new Map(
      (rawIndexRecord.mockTemplates ?? []).map((template) => [String(template.id ?? ""), template])
    );
    if (index.subjectId !== subject.id) {
      throw new Error(`${indexPath} has subjectId "${index.subjectId}", expected "${subject.id}".`);
    }
    if (index.bankVersion !== subject.questionBankVersion) {
      throw new Error(
        `${indexPath} bankVersion ${index.bankVersion} does not match ${subject.id} subject version ${subject.questionBankVersion}.`
      );
    }

    const bankPath = path.join(root, "data", "questions", subject.id, "bank.json");
    const rawBank = readJson(bankPath);
    const bank = QuestionBankSchema.parse(rawBank);
    if (bank.subjectId !== subject.id) {
      throw new Error(`${bankPath} has subjectId "${bank.subjectId}", expected "${subject.id}".`);
    }
    if (bank.version !== index.bankVersion) {
      throw new Error(
        `${bankPath} version ${bank.version} does not match exam index version ${index.bankVersion}.`
      );
    }
    const byId = new Map(bank.questions.map((question) => [question.id, question]));

    for (const exam of index.exams) {
      const { questionIds, mockTemplate } = questionIdsForExam(index, exam, bank.questions);
      if (!questionIds.length) throw new Error(`${subject.id}/${exam.id} resolves to no questions.`);
      const questions = questionIds.map((id) => {
        const question = byId.get(id);
        if (!question) throw new Error(`${subject.id}/${exam.id} references missing question "${id}".`);
        return question;
      });
      const sourceExam = rawExamById.get(exam.id);
      if (!sourceExam) throw new Error(`${indexPath} is missing raw exam record "${exam.id}".`);
      const sourceTemplate = exam.templateId ? rawTemplateById.get(exam.templateId) : undefined;
      if (exam.templateId && !sourceTemplate) {
        throw new Error(`${indexPath} is missing raw mock template "${exam.templateId}".`);
      }
      resolved.push({
        subject,
        exam,
        bankVersion: bank.version,
        mockTemplate,
        questionIds,
        questions,
        sourceExam,
        sourceTemplate,
      });
    }
  }
  return resolved;
}
