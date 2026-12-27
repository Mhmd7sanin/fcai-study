#!/usr/bin/env node
/**
 * Question bank validation script.
 * Validates all questions in bank.json against Zod schemas.
 * Rejects invalid content — never silently skips.
 */

import * as fs from "fs";
import * as path from "path";
import { z } from "zod";

// --- Zod schemas (matching docs/architecture/content-schema.md) ---

const QuestionBaseSchema = z.object({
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
    "historical_exam",
    "textbook_exercise",
    "lab",
    "lecture_example",
    "reframed",
    "new",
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

const MCQSchema = QuestionBaseSchema.extend({
  questionType: z.literal("mcq"),
  options: z.array(z.object({ id: z.string(), text: z.string() })).min(2),
  correctOptionId: z.string(),
  explanation: z.string().min(1),
});

const MSQSchema = QuestionBaseSchema.extend({
  questionType: z.literal("msq"),
  options: z.array(z.object({ id: z.string(), text: z.string() })).min(2),
  correctOptionIds: z.array(z.string()).min(1),
  optionExplanations: z.record(z.string()),
});

const TrueFalseSchema = QuestionBaseSchema.extend({
  questionType: z.literal("true_false"),
  correctAnswer: z.boolean(),
  explanation: z.string().min(1),
});

const EssaySchema = QuestionBaseSchema.extend({
  questionType: z.literal("essay"),
  modelAnswer: z.string().min(1),
  markingScheme: z.array(z.object({ step: z.string(), marks: z.number() })),
  commonMistakes: z.array(z.string()).default([]),
  selfAssessmentOptions: z.array(z.enum(["correct", "partially_correct", "incorrect"])),
});

const QuestionSchema = z.discriminatedUnion("questionType", [
  MCQSchema,
  MSQSchema,
  TrueFalseSchema,
  EssaySchema,
]);

// --- Validation ---

interface ValidationResult {
  passed: boolean;
  errors: string[];
  questionId: string;
}

function validateQuestion(q: unknown): ValidationResult {
  const result = QuestionSchema.safeParse(q);
  if (result.success) {
    return { passed: true, errors: [], questionId: (q as any).id };
  }
  const errors = result.error.issues.map((issue) => `${issue.path.join(".")}: ${issue.message}`);
  return { passed: false, errors, questionId: (q as any).id ?? "unknown" };
}

function validateBank(bankPath: string) {
  const bank = JSON.parse(fs.readFileSync(bankPath, "utf-8"));
  const questions: unknown[] = bank.questions;

  console.log(`Validating ${questions.length} questions from ${bankPath}...\n`);

  let passed = 0;
  let failed = 0;
  const allErrors: Array<{ questionId: string; errors: string[] }> = [];

  for (const q of questions) {
    const result = validateQuestion(q);
    if (result.passed) {
      passed++;
    } else {
      failed++;
      allErrors.push(result);
    }
  }

  console.log(`Passed: ${passed}`);
  console.log(`Failed: ${failed}`);

  if (allErrors.length > 0) {
    console.log("\n--- Validation Errors ---");
    for (const { questionId, errors } of allErrors) {
      console.log(`\nQuestion ${questionId}:`);
      for (const err of errors) {
        console.log(`  - ${err}`);
      }
    }
    process.exit(1);
  }

  console.log("\n✓ All questions validated successfully");
}

const bankPath = process.argv[2] || path.join(process.cwd(), "data", "questions", "computer-architecture", "bank.json");
validateBank(bankPath);
