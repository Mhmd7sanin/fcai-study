#!/usr/bin/env node
/**
 * Content validation for the CAO question bank.
 *
 * Usage:
 *   npx tsx scripts/question-processing/validate.ts [path-to-bank-or-part.json] [--coverage]
 *
 * Accepts either a full bank ({ subjectId, version, questions: [] }) or a part file
 * (a bare array of questions). Rejects invalid content — never silently skips.
 */
import * as fs from "node:fs";
import * as path from "node:path";
import { QuestionBankSchema, QuestionSchema, type QuestionInput } from "../shared/schema";

const ROOT = process.cwd();
const DATA = path.join(ROOT, "data");
// Subject paths and the topic vocabulary are resolved per subject in main():
// everything subject-specific comes from data/, never from constants here.

type RawQuestion = Record<string, any>;

function readJson(p: string): any {
  return JSON.parse(fs.readFileSync(p, "utf8"));
}

function normalize(text: string): string {
  return text.toLowerCase().replace(/\s+/g, " ").trim();
}

function validateWithSchema(raw: unknown, label: string, errors: string[]) {
  const parsed = QuestionSchema.safeParse(raw);
  if (!parsed.success) {
    for (const issue of parsed.error.issues) {
      errors.push(`${label}: ${issue.path.join(".") || "(root)"} — ${issue.message}`);
    }
    return null;
  }
  return parsed.data as QuestionInput;
}

function main() {
  const args = process.argv.slice(2);
  const writeCoverage = args.includes("--coverage");
  const fileArg = args.find((a) => !a.startsWith("--"));
  const subjectFlag = args
    .find((a) => a.startsWith("--subject="))
    ?.slice("--subject=".length);

  // No target and no subject: validate every available subject's bank.
  if (!fileArg && !subjectFlag) {
    const subjectsDir = path.join(DATA, "subjects");
    const ids = fs
      .readdirSync(subjectsDir)
      .filter((f) => f.endsWith(".subject.json"))
      .map((f) => readJson(path.join(subjectsDir, f)))
      .filter((s) => s.status === "available")
      .map((s) => s.id as string)
      .filter((id) => fs.existsSync(path.join(DATA, "questions", id, "bank.json")));
    const tsxCli = path.join(ROOT, "node_modules", "tsx", "dist", "cli.mjs");
    let failed = false;
    for (const id of ids) {
      const bankPath = path.join(DATA, "questions", id, "bank.json");
      const extra = writeCoverage ? ["--coverage"] : [];
      const code = require("node:child_process").spawnSync(
        process.execPath,
        [tsxCli, path.join(ROOT, "scripts", "question-processing", "validate.ts"), bankPath, `--subject=${id}`, ...extra],
        { stdio: "inherit", cwd: ROOT }
      ).status;
      if (code !== 0) failed = true;
    }
    if (failed) process.exit(1);
    return;
  }

  const target = fileArg
    ? path.resolve(fileArg)
    : path.join(DATA, "questions", subjectFlag ?? "coa", "bank.json");
  const isBankMode = !fileArg;

  // Resolve the subject from --subject, the target file, or its path.
  let subjectId = subjectFlag;
  if (!subjectId && fs.existsSync(target)) {
    try {
      const sniffed = readJson(target);
      subjectId =
        sniffed.subjectId ??
        (Array.isArray(sniffed) ? sniffed[0]?.subjectId : undefined);
    } catch {
      // fall through to the path-based guess below
    }
  }
  if (!subjectId) {
    const segments = target.split(path.sep);
    const qi = segments.lastIndexOf("questions");
    subjectId = qi >= 0 && segments[qi + 1] ? segments[qi + 1] : "coa";
  }
  const SUBJECT_PATH = path.join(DATA, "subjects", `${subjectId}.subject.json`);
  const EXAMS_PATH = path.join(DATA, "exams", subjectId, "index.json");
  const MATERIALS_PATH = path.join(DATA, "materials", subjectId, "index.json");
  const coveragePath = path.join(DATA, "questions", subjectId, "coverage-matrix.json");

  const subject = readJson(SUBJECT_PATH);
  const examsIndex = readJson(EXAMS_PATH);
  const materialsIndex = readJson(MATERIALS_PATH);
  // Generator vocabulary is per-subject data (exams generation profile),
  // falling back to the topics the mock template slots ask for.
  const TOPIC_VOCAB = new Set<string>(
    examsIndex.generation?.topicVocabulary ??
      (examsIndex.mockTemplates ?? []).flatMap((tpl: any) =>
        tpl.slots.flatMap((s: any) => s.topics as string[])
      )
  );

  const chapters = new Map<string, any>(subject.chapters.map((c: any) => [c.id, c]));
  const lectures = new Map<string, any>(subject.lectures.map((l: any) => [l.id, l]));
  const examById = new Map<string, any>(
    examsIndex.exams.filter((e: any) => e.group !== "mock").map((e: any) => [e.id, e])
  );
  const materialByBasename = new Map<string, any>();
  for (const m of materialsIndex.materials) {
    const base = path.basename(m.sourceFile || "");
    if (base) materialByBasename.set(base, m);
  }

  let rawQuestions: unknown[] = [];
  let bankVersion: number | undefined;
  if (isBankMode) {
    const bank = readJson(target);
    const parsed = QuestionBankSchema.safeParse(bank);
    if (!parsed.success) {
      console.error("Bank envelope invalid:");
      for (const issue of parsed.error.issues) console.error(`  - ${issue.path.join(".")}: ${issue.message}`);
      process.exit(1);
    }
    rawQuestions = bank.questions;
    bankVersion = bank.version;
  } else {
    const content = readJson(target);
    rawQuestions = Array.isArray(content) ? content : content.questions;
    if (!Array.isArray(rawQuestions)) {
      console.error(`No question array found in ${target}`);
      process.exit(1);
    }
  }

  const errors: string[] = [];
  const warnings: string[] = [];
  const questions: QuestionInput[] = [];

  rawQuestions.forEach((raw, i) => {
    const label = `questions[${i}] ${(raw as RawQuestion)?.id ?? "?"}`;
    const parsed = validateWithSchema(raw, label, errors);
    if (parsed) questions.push(parsed);
  });

  // ---- Per-question semantic checks -----------------------------------------
  const idSeen = new Map<string, number>();
  const textSeen = new Map<string, string>();

  for (const q of questions) {
    const qq = q as RawQuestion;
    const id = qq.id as string;

    idSeen.set(id, (idSeen.get(id) ?? 0) + 1);
    const norm = normalize(qq.questionText.replace(/```[\s\S]*?```/g, " "));
    if (textSeen.has(norm)) errors.push(`${id}: duplicate question text with ${textSeen.get(norm)}`);
    else textSeen.set(norm, id);

    const chapter = chapters.get(qq.chapterId);
    if (!chapter) errors.push(`${id}: unknown chapterId ${qq.chapterId}`);
    if (qq.lectureId) {
      const lec = lectures.get(qq.lectureId);
      if (!lec) errors.push(`${id}: unknown lectureId ${qq.lectureId}`);
    }
    if (qq.sectionId && chapter) {
      const valid = chapter.sections.some((s: any) => s.id === qq.sectionId);
      const excluded = (chapter.excludedSections ?? []).includes(qq.sectionId);
      if (!valid) errors.push(`${id}: section ${qq.sectionId} not in chapter ${qq.chapterId}`);
      if (excluded) errors.push(`${id}: section ${qq.sectionId} is excluded by the syllabus`);
    }

    for (const topic of qq.topics) {
      if (!TOPIC_VOCAB.has(topic)) warnings.push(`${id}: topic "${topic}" is outside the mock-generator vocabulary`);
    }
    for (const concept of qq.concepts) {
      if (!concept || concept.trim().length < 2) errors.push(`${id}: empty concept`);
    }
    if (qq.marks > 40) errors.push(`${id}: marks ${qq.marks} look implausible`);

    if (qq.type === "mcq" || qq.type === "msq" || qq.type === "true_false") {
      const optionIds = qq.options.map((o: any) => o.id);
      if (new Set(optionIds).size !== optionIds.length) errors.push(`${id}: duplicate option ids`);
      for (const cid of qq.correctOptionIds) {
        if (!optionIds.includes(cid)) errors.push(`${id}: correct option "${cid}" not in options`);
      }
      if (qq.type === "true_false") {
        if (qq.correctOptionIds[0] !== "true" && qq.correctOptionIds[0] !== "false") {
          errors.push(`${id}: true_false correctOptionIds must be "true" or "false"`);
        }
      }
      if (qq.type === "msq") {
        const keys = Object.keys(qq.optionExplanations).sort();
        const expected = [...optionIds].sort();
        if (JSON.stringify(keys) !== JSON.stringify(expected)) {
          errors.push(`${id}: optionExplanations keys must match every option id`);
        }
        if (qq.correctOptionIds.length < 2) errors.push(`${id}: msq needs at least two correct options`);
      }
      if (qq.type === "mcq" && qq.options.length < 3) warnings.push(`${id}: mcq has fewer than 3 options`);
    }

    if (qq.type === "essay") {
      const sum = qq.markingScheme.reduce((a: number, s: any) => a + s.marks, 0);
      if (Math.abs(sum - qq.marks) > 0.01) {
        errors.push(`${id}: markingScheme sums to ${sum} but marks is ${qq.marks}`);
      }
      if (!qq.commonMistakes?.length) errors.push(`${id}: essay needs commonMistakes`);
    }

    // Source reference checks
    const src = qq.source;
    if (src.type === "historical_exam") {
      if (!src.examRef) errors.push(`${id}: historical_exam requires source.examRef`);
      else if (!examById.has(src.examRef)) errors.push(`${id}: unknown examRef ${src.examRef}`);
      if (!src.filename) errors.push(`${id}: historical_exam requires source.filename`);
      if (!src.examQuestion) warnings.push(`${id}: historical_exam without source.examQuestion`);
    }
    if (src.filename) {
      const base = path.basename(src.filename);
      const mat = materialByBasename.get(base);
      if (!mat) warnings.push(`${id}: source.filename "${src.filename}" does not match a material file`);
      else if (src.page !== undefined && mat.pageCount && src.page > mat.pageCount) {
        errors.push(`${id}: source.page ${src.page} exceeds page count ${mat.pageCount} of ${base}`);
      }
    }
    if (!src.filename && !src.section && !src.examRef) {
      errors.push(`${id}: source needs at least one locator (filename, section or examRef)`);
    }
    if (qq.status !== "verified") warnings.push(`${id}: status is ${qq.status}`);
  }

  for (const [id, count] of idSeen) {
    if (count > 1) errors.push(`duplicate question id: ${id} (${count}×)`);
  }

  // ---- Bank-level integrity --------------------------------------------------
  if (isBankMode) {
    const byId = new Map<string, QuestionInput>(questions.map((q) => [(q as RawQuestion).id, q]));

    for (const exam of examsIndex.exams.filter((e: any) => e.group !== "mock")) {
      for (const qid of exam.questionIds ?? []) {
        if (!byId.has(qid)) errors.push(`exam ${exam.id}: references missing question ${qid}`);
      }
      if (exam.duplicateOf) {
        const original = examById.get(exam.duplicateOf);
        if (!original) errors.push(`exam ${exam.id}: duplicateOf unknown exam ${exam.duplicateOf}`);
        else if (JSON.stringify(original.questionIds) !== JSON.stringify(exam.questionIds)) {
          errors.push(`exam ${exam.id}: duplicate paper must reference the same question ids as ${exam.duplicateOf}`);
        }
      }
      if (!exam.questionIds?.length) errors.push(`exam ${exam.id}: has no questions`);
    }

    const eligible = questions.filter((q) => q.type === "essay" && q.marks >= 5) as RawQuestion[];
    for (const template of examsIndex.mockTemplates) {
      for (const slot of template.slots) {
        if (slot.kind === "mcq" || slot.kind === "true_false") {
          const want = slot.count ?? 1;
          const pool = questions.filter(
            (q) => q.type === slot.kind && (q.topics as string[]).some((t) => slot.topics.includes(t))
          );
          if (pool.length < want) {
            errors.push(`mock template ${template.id} slot "${slot.label}": only ${pool.length} ${slot.kind} questions (need ${want})`);
          } else if (pool.length < want * 2) {
            warnings.push(`mock template ${template.id} slot "${slot.label}": only ${pool.length} ${slot.kind} questions — objective items will repeat across seeds`);
          }
          continue;
        }
        const matches = eligible.filter((q) => (q.topics as string[]).some((t) => slot.topics.includes(t)));
        if (matches.length === 0) {
          errors.push(`mock template ${template.id} slot "${slot.label}": no eligible essay (marks >= 5) for topics ${slot.topics.join(", ")}`);
        }
        const distinct = new Set(matches.map((m) => m.id));
        if (slot.topics.length === 1 && distinct.size < 3) {
          warnings.push(`mock template ${template.id} slot "${slot.label}": only ${distinct.size} eligible essays — mocks will repeat across seeds`);
        }
      }
    }

    // Coverage: every core section needs at least one question, except sections the subject record lists as coverageExemptSections
    for (const chapter of subject.chapters) {
      const qs = questions.filter((q) => q.chapterId === chapter.id) as RawQuestion[];
      if (qs.length < 6) errors.push(`chapter ${chapter.id}: only ${qs.length} questions (need >= 6)`);
      for (const section of chapter.sections) {
        if ((chapter.coverageExemptSections ?? []).includes(section.id)) continue;
        const count = qs.filter((q) => q.sectionId === section.id).length;
        if (count === 0) errors.push(`coverage gap: ${chapter.id} §${section.id} ${section.title} has no question`);
      }
    }

    if (writeCoverage) {
      const matrix = {
        subjectId: subject.id,
        bankVersion: bankVersion ?? subject.questionBankVersion,
        generatedAt: new Date().toISOString(),
        totalQuestions: questions.length,
        byType: questions.reduce((acc: Record<string, number>, q) => {
          acc[q.type] = (acc[q.type] ?? 0) + 1;
          return acc;
        }, {}),
        bySourceType: questions.reduce((acc: Record<string, number>, q) => {
          acc[q.source.type] = (acc[q.source.type] ?? 0) + 1;
          return acc;
        }, {}),
        chapters: subject.chapters.map((chapter: any) => {
          const qs = questions.filter((q) => q.chapterId === chapter.id) as RawQuestion[];
          return {
            chapterId: chapter.id,
            title: chapter.title,
            range: chapter.range,
            questionCount: qs.length,
            sections: chapter.sections.map((section: any) => {
              const sq = qs.filter((q) => q.sectionId === section.id);
              const excluded = (chapter.excludedSections ?? []).includes(section.id);
              return {
                id: section.id,
                title: section.title,
                status: excluded ? "excluded" : sq.length > 0 ? "covered" : "gap",
                questionCount: sq.length,
                questionIds: sq.map((q) => q.id),
                concepts: [...new Set(sq.flatMap((q) => q.concepts))],
              };
            }),
          };
        }),
      };
      fs.mkdirSync(path.dirname(coveragePath), { recursive: true });
      fs.writeFileSync(coveragePath, JSON.stringify(matrix, null, 2) + "\n");
      console.log(`Coverage matrix written: ${path.relative(ROOT, coveragePath)}`);
    }
  }

  console.log(`\nValidated ${questions.length} questions from ${path.relative(ROOT, target)}`);
  console.log(`Errors: ${errors.length} · Warnings: ${warnings.length}`);
  if (warnings.length) {
    console.log("\nWarnings:");
    for (const w of warnings) console.log(`  ! ${w}`);
  }
  if (errors.length) {
    console.log("\nErrors:");
    for (const e of errors) console.log(`  x ${e}`);
    process.exit(1);
  }
  console.log("\nOK — content is valid.");
}

main();
