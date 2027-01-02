#!/usr/bin/env node
/**
 * Content validation — checks every canonical dataset under data/ plus the raw
 * subject files and study-guide PDFs they reference.
 *
 * Usage: npm run validate:content   (or: npx tsx scripts/validation/validate-content.ts)
 */
import * as fs from "node:fs";
import * as path from "node:path";
import { createHash } from "node:crypto";
import { z } from "zod";
import { PDFDocument } from "pdf-lib";
import { QuestionBankSchema, SubjectSchema } from "../shared/schema";
import { generateMockPaper } from "../../web/src/lib/mocks";

const ROOT = process.cwd();
const DATA = path.join(ROOT, "data");
const SUBJECTS = path.join(ROOT, "subjects");

const errors: string[] = [];
const warnings: string[] = [];

const fail = (msg: string) => errors.push(msg);
const warn = (msg: string) => warnings.push(msg);

function readJson(file: string): unknown | null {
  if (!fs.existsSync(file)) return null;
  try {
    return JSON.parse(fs.readFileSync(file, "utf8"));
  } catch (err) {
    fail(`${path.relative(ROOT, file)}: invalid JSON (${(err as Error).message})`);
    return null;
  }
}

async function pdfPageCount(file: string): Promise<number | null> {
  try {
    const doc = await PDFDocument.load(fs.readFileSync(file), { ignoreEncryption: true });
    return doc.getPageCount();
  } catch {
    return null;
  }
}

const MaterialsIndexSchema = z.object({
  subjectId: z.string().min(1),
  categories: z.array(
    z.object({ id: z.string().min(1), title: z.string().min(1), description: z.string().optional() })
  ),
  materials: z.array(
    z.object({
      id: z.string().min(1),
      title: z.string().min(1),
      category: z.string().min(1),
      kind: z.enum(["pdf", "image", "text"]),
      url: z.string().optional(),
      sourceFile: z.string().optional(),
      text: z.string().optional(),
      pageCount: z.number().int().positive().optional(),
      chapterIds: z.array(z.string()).optional(),
      instructor: z.string().min(1).optional(),
    })
  ),
});

const ExamsIndexSchema = z.object({
  subjectId: z.string().min(1),
  bankVersion: z.number().int().positive(),
  exams: z.array(
    z.object({
      id: z.string().min(1),
      title: z.string().min(1),
      group: z.string().min(1),
      durationMinutes: z.number().int().positive(),
      questionIds: z.array(z.string()),
      materialId: z.string().optional(),
      templateId: z.string().optional(),
      seed: z.number().int().positive().optional(),
    })
  ),
  mockTemplates: z.array(
    z.object({
      id: z.string().min(1),
      title: z.string().min(1),
      description: z.string().min(1),
      durationMinutes: z.number().int().positive(),
      slots: z
        .array(
          z.object({
            topics: z.array(z.string()).min(1),
            label: z.string().min(1),
            kind: z.enum(["essay", "mcq", "true_false"]).optional(),
            count: z.number().int().positive().optional(),
          })
        )
        .min(1),
    })
  ),
  // Per-subject exam-format profile: where the mock blueprint comes from.
  // Changing the professor's exam format starts here (see
  // docs/content-pipeline/updating-subject-content.md).
  generation: z
    .object({
      blueprintSource: z.literal("professor-uploaded-finals"),
      sourceExamIds: z.array(z.string().min(1)).min(1),
      deviationNote: z.string().optional(),
      topicVocabulary: z.array(z.string().min(1)).min(1),
      defaultScopes: z.array(z.string().min(1)).optional(),
      countMode: z.string().min(1).optional(),
      notes: z.string().optional(),
    })
    .strict(),
});

const GuidesIndexSchema = z.object({
  subjectId: z.string().min(1),
  guides: z.array(
    z.object({
      id: z.string().min(1),
      title: z.string().min(1),
      chapterId: z.string().min(1),
      sectionRange: z.string().min(1),
      description: z.string().min(1),
      pdfUrl: z.string().min(1),
      pageCount: z.number().int().positive(),
    })
  ),
});

const ExamCompanionsManifestSchema = z.object({
  subjectId: z.string().min(1),
  generatorVersion: z.string().min(1),
  exams: z.array(
    z.object({
      examId: z.string().min(1),
      sourceHash: z.string().min(1),
      pdfFile: z.string().min(1),
      pageCount: z.number().int().positive(),
    })
  ),
});

/**
 * Fingerprint the exact fixed paper and resolved question records. The generator
 * uses this same ordered JSON payload: subject, bank version, indexed exam,
 * mock template (when applicable), resolved question IDs/records and generator
 * version.
 */
function examCompanionSourceHash({
  subjectId,
  bankVersion,
  exam,
  template,
  questionIds,
  questions,
  generatorVersion,
}: {
  subjectId: string;
  bankVersion: number;
  exam: unknown;
  template: unknown;
  questionIds: string[];
  questions: unknown[];
  generatorVersion: string;
}): string {
  const source = JSON.stringify({
    subjectId,
    bankVersion,
    exam,
    template,
    questionIds,
    questions,
    generatorVersion,
  });
  return createHash("sha256").update(source).digest("hex");
}

function unique(ids: string[], label: string) {
  const seen = new Set<string>();
  for (const id of ids) {
    if (seen.has(id)) fail(`${label}: duplicate id "${id}"`);
    seen.add(id);
  }
}

function parseWith<S extends z.ZodTypeAny>(schema: S, raw: unknown, label: string) {
  const parsed = schema.safeParse(raw);
  if (!parsed.success) {
    for (const issue of parsed.error.issues) {
      fail(`${label}: ${issue.path.join(".") || "(root)"} — ${issue.message}`);
    }
    return null;
  }
  return parsed.data as z.infer<S>;
}

async function validateSubject(subject: z.infer<typeof SubjectSchema>) {
  const id = subject.id;
  const chapterIds = new Set(subject.chapters.map((c) => c.id));
  const lectureIds = new Set(subject.lectures.map((l) => l.id));
  unique(subject.chapters.map((c) => c.id), `${id} chapters`);
  unique(subject.lectures.map((l) => l.id), `${id} lectures`);
  unique(subject.labs.map((l) => l.id), `${id} labs`);
  for (const lec of subject.lectures) {
    if (!chapterIds.has(lec.chapterId)) fail(`${id} lecture ${lec.id}: unknown chapter ${lec.chapterId}`);
  }
  if (subject.status !== "available") return;

  const rawDir = path.join(SUBJECTS, id);
  const bankPath = path.join(DATA, "questions", id, "bank.json");
  const bankRaw = readJson(bankPath);
  if (!bankRaw) {
    fail(`${id}: missing ${path.relative(ROOT, bankPath)}`);
    return;
  }
  const bank = parseWith(QuestionBankSchema, bankRaw, `${id} bank`);
  if (!bank) return;
  if (bank.subjectId !== id) fail(`${id} bank: subjectId "${bank.subjectId}" does not match`);
  if (bank.version !== subject.questionBankVersion) {
    fail(`${id} bank: version ${bank.version} != subject.questionBankVersion ${subject.questionBankVersion}`);
  }
  unique(bank.questions.map((q) => q.id), `${id} questions`);
  const questionIds = new Set(bank.questions.map((q) => q.id));
  const sectionIds = new Map(subject.chapters.map((c) => [c.id, new Set(c.sections.map((s) => s.id))]));
  for (const q of bank.questions) {
    if (q.subjectId !== id) fail(`question ${q.id}: subjectId "${q.subjectId}" != "${id}"`);
    if (!chapterIds.has(q.chapterId)) fail(`question ${q.id}: unknown chapter ${q.chapterId}`);
    if (q.lectureId && !lectureIds.has(q.lectureId)) fail(`question ${q.id}: unknown lecture ${q.lectureId}`);
    if (q.sectionId && !sectionIds.get(q.chapterId)?.has(q.sectionId)) {
      warn(`question ${q.id}: section ${q.sectionId} not listed under ${q.chapterId}`);
    }
    if (q.type === "essay") {
      const sum = q.markingScheme.reduce((s, row) => s + row.marks, 0);
      if (Math.abs(sum - q.marks) > 1e-9) {
        fail(`question ${q.id}: marking scheme sums to ${sum}, marks = ${q.marks}`);
      }
    } else {
      const optIds = new Set(q.options.map((o) => o.id));
      for (const cid of q.correctOptionIds) {
        if (!optIds.has(cid)) fail(`question ${q.id}: correct option "${cid}" is not an option`);
      }
      if (q.type === "true_false") {
        for (const cid of q.correctOptionIds) {
          if (cid !== "true" && cid !== "false") fail(`question ${q.id}: true_false answer "${cid}"`);
        }
      }
      if (q.options.length !== optIds.size) fail(`question ${q.id}: duplicate option ids`);
    }
  }

  // --- Materials ------------------------------------------------------------
  const matPath = path.join(DATA, "materials", id, "index.json");
  const materials = parseWith(MaterialsIndexSchema, readJson(matPath), `${id} materials`);
  const materialIds = new Set<string>();
  if (materials) {
    if (materials.subjectId !== id) fail(`${id} materials: subjectId mismatch`);
    const categoryIds = new Set(materials.categories.map((c) => c.id));
    unique(materials.categories.map((c) => c.id), `${id} material categories`);
    unique(materials.materials.map((m) => m.id), `${id} materials`);
    for (const m of materials.materials) {
      materialIds.add(m.id);
      if (!categoryIds.has(m.category)) fail(`material ${m.id}: unknown category ${m.category}`);
      if (m.kind === "text") {
        if (!m.text?.trim()) fail(`material ${m.id}: text material has no text`);
        continue;
      }
      if (!m.url || !m.url.startsWith(`/content/${id}/originals/`)) {
        fail(`material ${m.id}: url must be under /content/${id}/originals/`);
      }
      if (!m.sourceFile) {
        fail(`material ${m.id}: missing sourceFile`);
        continue;
      }
      const source = path.resolve(rawDir, m.sourceFile);
      if (!fs.existsSync(source)) {
        fail(`material ${m.id}: source file missing (${m.sourceFile})`);
        continue;
      }
      if (m.kind === "pdf" && m.pageCount != null) {
        const actual = await pdfPageCount(source);
        if (actual == null) warn(`material ${m.id}: could not read PDF pages (${m.sourceFile})`);
        else if (actual !== m.pageCount) fail(`material ${m.id}: pageCount ${m.pageCount} != actual ${actual}`);
      }
    }
  }

  // --- Exams & mock templates -------------------------------------------------
  const examsPath = path.join(DATA, "exams", id, "index.json");
  const examsRaw = readJson(examsPath);
  const exams = parseWith(ExamsIndexSchema, examsRaw, `${id} exams`);
  if (exams) {
    if (exams.subjectId !== id) fail(`${id} exams: subjectId mismatch`);
    if (exams.bankVersion !== subject.questionBankVersion) {
      fail(`${id} exams: bankVersion ${exams.bankVersion} != ${subject.questionBankVersion}`);
    }
    unique(exams.exams.map((e) => e.id), `${id} exams`);
    unique(exams.mockTemplates.map((t) => t.id), `${id} mock templates`);
    // Product rules for every subject (see docs/content-pipeline/adding-a-subject.md):
    // exactly one mock template (final-style) and exactly five predefined mocks.
    // The template's duration/slots are NOT hardcoded here: they must match the
    // professor's uploaded finals listed in generation.sourceExamIds.
    if (exams.mockTemplates.length !== 1 || exams.mockTemplates[0]?.id !== "final") {
      fail(`${id} mock templates: must define exactly one final-style template`);
    }
    const examById = new Map(exams.exams.map((e) => [e.id, e]));
    const rawExamsIndex =
      examsRaw && typeof examsRaw === "object" ? (examsRaw as Record<string, unknown>) : {};
    const rawExamRecords = Array.isArray(rawExamsIndex.exams) ? rawExamsIndex.exams : [];
    const rawExamById = new Map(
      rawExamRecords
        .filter(
          (rawExam): rawExam is Record<string, unknown> =>
            Boolean(rawExam) && typeof rawExam === "object" && !Array.isArray(rawExam)
        )
        .filter((rawExam) => typeof rawExam.id === "string")
        .map((rawExam) => [rawExam.id as string, rawExam])
    );
    const rawTemplateRecords = Array.isArray(rawExamsIndex.mockTemplates)
      ? rawExamsIndex.mockTemplates
      : [];
    const rawTemplateById = new Map(
      rawTemplateRecords
        .filter(
          (rawTemplate): rawTemplate is Record<string, unknown> =>
            Boolean(rawTemplate) && typeof rawTemplate === "object" && !Array.isArray(rawTemplate)
        )
        .filter((rawTemplate) => typeof rawTemplate.id === "string")
        .map((rawTemplate) => [rawTemplate.id as string, rawTemplate])
    );
    for (const sourceId of exams.generation.sourceExamIds) {
      const source = examById.get(sourceId);
      if (!source || source.group !== "final") {
        fail(`${id} generation: sourceExam ${sourceId} is not a final exam in this index`);
      } else if (source.durationMinutes !== exams.mockTemplates[0]?.durationMinutes) {
        fail(
          `${id} generation: template duration ${exams.mockTemplates[0]?.durationMinutes} min != ${sourceId} duration ${source.durationMinutes} min — update the template to match the professor's final`
        );
      }
    }
    // Per-subject exam-structure spec: the real paper format the mock blueprint
    // mirrors (data/exams/<id>/exam-structure.json). derivedFromExams must point
    // at exams in this index.
    const structurePath = path.join(DATA, "exams", id, "exam-structure.json");
    if (!fs.existsSync(structurePath)) {
      warn(`${id}: exam-structure.json missing — record the paper format the mock blueprint mirrors`);
    } else {
      try {
        const structure = readJson(structurePath) as { subjectId?: string; derivedFromExams?: string[] };
        if (structure.subjectId !== id) fail(`${id} exam-structure: subjectId mismatch`);
        for (const ref of structure.derivedFromExams ?? []) {
          if (!examById.has(ref)) fail(`${id} exam-structure: derivedFromExams unknown exam ${ref}`);
        }
      } catch {
        fail(`${id} exam-structure: unreadable JSON`);
      }
    }
    const predefinedMocks = exams.exams.filter((e) => e.group === "mock");
    if (predefinedMocks.length !== 5) {
      fail(`${id} exams: must define exactly 5 predefined mocks, found ${predefinedMocks.length}`);
    }
    const templateIds = new Set(exams.mockTemplates.map((t) => t.id));
    for (const exam of exams.exams) {
      if (exam.group === "mock") {
        if (!exam.templateId || !templateIds.has(exam.templateId)) {
          fail(`mock ${exam.id}: unknown template ${exam.templateId ?? "(none)"}`);
        }
        if (exam.seed == null) fail(`mock ${exam.id}: missing seed`);
        if (exam.questionIds.length !== 0) {
          fail(`mock ${exam.id}: questionIds must stay empty — generated at runtime from the seed`);
        }
      } else {
        if (exam.questionIds.length === 0) fail(`exam ${exam.id}: has no questions`);
        for (const qid of exam.questionIds) {
          if (!questionIds.has(qid)) fail(`exam ${exam.id}: unknown question ${qid}`);
        }
        if (exam.materialId && materials && !materialIds.has(exam.materialId)) {
          fail(`exam ${exam.id}: unknown materialId ${exam.materialId}`);
        }
      }
    }

    // --- Exam companion PDFs -------------------------------------------------
    const expectedCompanions = exams.exams.filter(
      (exam) => exam.group === "midterm" || exam.group === "final" || exam.group === "mock"
    );
    const manifestPath = path.join(DATA, "exam-companions", id, "manifest.json");
    const manifestRaw = readJson(manifestPath);
    const manifest = fs.existsSync(manifestPath)
      ? parseWith(
          ExamCompanionsManifestSchema,
          manifestRaw,
          `${id} exam companion manifest`
        )
      : null;
    if (!manifest) {
      if (!fs.existsSync(manifestPath)) fail(`${id}: missing ${path.relative(ROOT, manifestPath)}`);
    } else {
      if (manifest.subjectId !== id) fail(`${id} exam companion manifest: subjectId mismatch`);
      const manifestExamIds = manifest.exams.map((entry) => entry.examId);
      unique(manifestExamIds, `${id} exam companion manifest exams`);
      const expectedById = new Map(expectedCompanions.map((exam) => [exam.id, exam]));
      const manifestById = new Map(manifest.exams.map((entry) => [entry.examId, entry]));
      for (const exam of expectedCompanions) {
        const entry = manifestById.get(exam.id);
        if (!entry) {
          fail(`${id} exam companion manifest: missing exam ${exam.id}`);
          continue;
        }

        const expectedPdfFile = `pdfs/${exam.id}.pdf`;
        if (entry.pdfFile !== expectedPdfFile) {
          fail(
            `${id} exam companion ${exam.id}: pdfFile must be "${expectedPdfFile}", got "${entry.pdfFile}"`
          );
          continue;
        }

        const companionRoot = path.join(DATA, "exam-companions", id);
        const pdfPath = path.resolve(companionRoot, entry.pdfFile);
        const pdfRelative = path.relative(companionRoot, pdfPath);
        if (pdfRelative.startsWith("..") || path.isAbsolute(pdfRelative)) {
          fail(`${id} exam companion ${exam.id}: PDF reference escapes its subject directory`);
          continue;
        }
        if (!fs.existsSync(pdfPath)) {
          fail(`${id} exam companion ${exam.id}: PDF missing (${path.relative(ROOT, pdfPath)})`);
          continue;
        }

        const actualPageCount = await pdfPageCount(pdfPath);
        if (actualPageCount == null) {
          fail(`${id} exam companion ${exam.id}: could not read PDF`);
        } else if (actualPageCount !== entry.pageCount) {
          fail(
            `${id} exam companion ${exam.id}: pageCount ${entry.pageCount} != actual ${actualPageCount}`
          );
        }

        const template = exam.group === "mock"
          ? exams.mockTemplates.find((candidate) => candidate.id === exam.templateId)
          : undefined;
        const rawTemplate = exam.templateId ? rawTemplateById.get(exam.templateId) : undefined;
        const questionIds =
          exam.group === "mock" && template && exam.seed != null
            ? generateMockPaper(
                template as Parameters<typeof generateMockPaper>[0],
                bank.questions as Parameters<typeof generateMockPaper>[1],
                { kind: "full" },
                exam.seed
              ).questionIds
            : exam.questionIds;
        const questionById = new Map(bank.questions.map((question) => [question.id, question]));
        const resolvedQuestions = questionIds
          .map((questionId) => questionById.get(questionId))
          .filter((question) => question != null);
        const rawExam = rawExamById.get(exam.id);
        if (!rawExam || resolvedQuestions.length !== questionIds.length) {
          fail(`${id} exam companion ${exam.id}: cannot resolve current source records`);
          continue;
        }
        const expectedHash = examCompanionSourceHash({
          subjectId: id,
          bankVersion: exams.bankVersion,
          exam: rawExam,
          template: rawTemplate,
          questionIds,
          questions: resolvedQuestions,
          generatorVersion: manifest.generatorVersion,
        });
        if (entry.sourceHash !== expectedHash) {
          fail(`${id} exam companion ${exam.id}: sourceHash is stale`);
        }
      }
      for (const entry of manifest.exams) {
        if (!expectedById.has(entry.examId)) {
          fail(`${id} exam companion manifest: unknown exam ${entry.examId}`);
        }
      }
    }
  }

  // --- Study guides -----------------------------------------------------------
  const guidesPath = path.join(DATA, "study-guides", id, "index.json");
  const guides = parseWith(GuidesIndexSchema, readJson(guidesPath), `${id} study guides`);
  if (guides) {
    if (guides.subjectId !== id) fail(`${id} guides: subjectId mismatch`);
    unique(guides.guides.map((g) => g.id), `${id} guides`);
    const guidedChapters = new Set(guides.guides.map((g) => g.chapterId));
    for (const chapter of subject.chapters) {
      if (!guidedChapters.has(chapter.id)) warn(`${id}: chapter ${chapter.id} has no visual study guide`);
    }
    for (const g of guides.guides) {
      if (!chapterIds.has(g.chapterId)) fail(`guide ${g.id}: unknown chapter ${g.chapterId}`);
      const file = g.pdfUrl.split("/").pop() ?? "";
      if (!g.pdfUrl.startsWith(`/content/${id}/study-guides/`) || !file.endsWith(".pdf")) {
        fail(`guide ${g.id}: pdfUrl must point under /content/${id}/study-guides/`);
      }
      const pdf = path.join(DATA, "study-guides", id, "pdfs", file);
      if (!fs.existsSync(pdf)) {
        fail(`guide ${g.id}: PDF missing (${path.relative(ROOT, pdf)})`);
        continue;
      }
      const actual = await pdfPageCount(pdf);
      if (actual == null) warn(`guide ${g.id}: could not read PDF pages`);
      else if (actual !== g.pageCount) fail(`guide ${g.id}: pageCount ${g.pageCount} != actual ${actual}`);
    }
  }

  // --- Coverage matrix ----------------------------------------------------------
  const matrixPath = path.join(DATA, "questions", id, "coverage-matrix.json");
  const matrix = readJson(matrixPath) as {
    chapters?: { sections?: { questionIds?: string[] }[] }[];
    totalQuestions?: number;
  } | null;
  if (!matrix) {
    warn(`${id}: coverage-matrix.json missing — run "npm run coverage"`);
  } else {
    const covered = new Set<string>();
    for (const ch of matrix.chapters ?? []) {
      for (const sec of ch.sections ?? []) for (const qid of sec.questionIds ?? []) covered.add(qid);
    }
    for (const qid of questionIds) {
      if (!covered.has(qid)) fail(`coverage matrix: question ${qid} is not listed`);
    }
    if (matrix.totalQuestions !== bank.questions.length) {
      fail(`coverage matrix: totalQuestions ${matrix.totalQuestions} != ${bank.questions.length}`);
    }
  }
}

async function main() {
  const subjectDir = path.join(DATA, "subjects");
  const files = fs.existsSync(subjectDir)
    ? fs.readdirSync(subjectDir).filter((f) => f.endsWith(".subject.json")).sort()
    : [];
  if (files.length === 0) fail("data/subjects: no .subject.json files found");

  const subjects: z.infer<typeof SubjectSchema>[] = [];
  for (const file of files) {
    const parsed = parseWith(SubjectSchema, readJson(path.join(subjectDir, file)), `subject ${file}`);
    if (parsed) subjects.push(parsed);
  }
  unique(subjects.map((s) => s.id), "subjects");
  unique(subjects.map((s) => String(s.order)), "subject order");

  for (const subject of subjects) await validateSubject(subject);

  const available = subjects.filter((s) => s.status === "available").map((s) => s.id);
  console.log(`Subjects: ${subjects.map((s) => `${s.id}(${s.status})`).join(", ")}`);
  console.log(`Validated available content: ${available.join(", ") || "(none)"}`);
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
  console.log("\nOK — repository content is valid.");
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
