import { createHash } from "node:crypto";
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { PDFDocument } from "pdf-lib";
import { buildTypstDocument } from "./document";
import {
  GENERATOR_VERSION,
  loadResolvedExams,
  type ResolvedExam,
} from "./exam-data";

const ROOT = process.cwd();

interface ManifestExam {
  examId: string;
  sourceHash: string;
  pdfFile: string;
  pageCount: number;
}

interface SubjectManifest {
  subjectId: string;
  generatorVersion: string;
  exams: ManifestExam[];
}

interface StagedOutput {
  subjectId: string;
  examId: string;
  stagedPdf: string;
  outputPdf: string;
  manifestExam: ManifestExam;
}

export function sourceFingerprint(resolved: ResolvedExam): string {
  // Keep this object shape and insertion order aligned with
  // scripts/validation/validate-content.ts:examCompanionSourceHash.
  const serialized = JSON.stringify({
    subjectId: resolved.subject.id,
    bankVersion: resolved.bankVersion,
    exam: resolved.sourceExam,
    template: resolved.sourceTemplate,
    questionIds: resolved.questionIds,
    questions: resolved.questions,
    generatorVersion: GENERATOR_VERSION,
  });
  return createHash("sha256").update(serialized, "utf8").digest("hex");
}

function ensureTypst(): void {
  try {
    execFileSync("typst", ["--version"], { stdio: "pipe" });
  } catch {
    throw new Error("Typst CLI is required. Install Typst 0.14 or newer and ensure `typst` is on PATH.");
  }
}

function subjectOutputDirectory(root: string, subjectId: string): string {
  return path.join(root, "data", "exam-companions", subjectId);
}

function compileExam(resolved: ResolvedExam, tempRoot: string, root: string): StagedOutput {
  const { subject, exam } = resolved;
  const outRelative = path.join(subject.id, exam.id);
  const tempDir = path.join(tempRoot, outRelative);
  fs.mkdirSync(tempDir, { recursive: true });
  const built = buildTypstDocument(resolved);
  const sourcePath = path.join(tempDir, `${exam.id}.typ`);
  const stagedPdf = path.join(tempDir, `${exam.id}.pdf`);

  fs.writeFileSync(sourcePath, built.source, "utf8");
  for (const asset of built.assets) {
    fs.writeFileSync(path.join(tempDir, asset.filename), asset.svg, "utf8");
  }

  try {
    execFileSync(
      "typst",
      ["compile", "--root", tempRoot, sourcePath, stagedPdf],
      { stdio: "inherit" }
    );
  } catch (error) {
    throw new Error(
      `Typst failed for ${subject.id}/${exam.id}: ${error instanceof Error ? error.message : String(error)}`
    );
  }

  return {
    subjectId: subject.id,
    examId: exam.id,
    stagedPdf,
    outputPdf: path.join(subjectOutputDirectory(root, subject.id), "pdfs", `${exam.id}.pdf`),
    manifestExam: {
      examId: exam.id,
      sourceHash: sourceFingerprint(resolved),
      pdfFile: `pdfs/${exam.id}.pdf`,
      pageCount: 0,
    },
  };
}

async function compileResolvedExam(
  resolved: ResolvedExam,
  tempRoot: string,
  root: string
): Promise<StagedOutput> {
  const staged = compileExam(resolved, tempRoot, root);
  const pdf = await PDFDocument.load(fs.readFileSync(staged.stagedPdf));
  staged.manifestExam.pageCount = pdf.getPageCount();
  return staged;
}

function writeOutputs(outputs: StagedOutput[], root: string): void {
  const manifests = new Map<string, SubjectManifest>();
  for (const output of outputs) {
    const manifest = manifests.get(output.subjectId) ?? {
      subjectId: output.subjectId,
      generatorVersion: GENERATOR_VERSION,
      exams: [],
    };
    manifest.exams.push(output.manifestExam);
    manifests.set(output.subjectId, manifest);
  }

  for (const [subjectId, manifest] of manifests) {
    const subjectDir = subjectOutputDirectory(root, subjectId);
    const pdfDir = path.join(subjectDir, "pdfs");
    fs.mkdirSync(pdfDir, { recursive: true });
    for (const output of outputs.filter((item) => item.subjectId === subjectId)) {
      fs.copyFileSync(output.stagedPdf, output.outputPdf);
      console.log(`Generated ${path.relative(ROOT, output.outputPdf)} (${output.manifestExam.pageCount} pages)`);
    }
    fs.writeFileSync(
      path.join(subjectDir, "manifest.json"),
      `${JSON.stringify(manifest, null, 2)}\n`,
      "utf8"
    );
  }
}

export async function buildExamCompanions(root = ROOT): Promise<number> {
  ensureTypst();
  const resolved = loadResolvedExams(root);
  if (!resolved.length) throw new Error("No available indexed exams were found.");
  const tempRoot = fs.mkdtempSync(path.join(os.tmpdir(), "qb-exam-companions-"));

  try {
    const outputs: StagedOutput[] = [];
    for (const paper of resolved) {
      console.log(`Building ${paper.subject.id}/${paper.exam.id}…`);
      outputs.push(await compileResolvedExam(paper, tempRoot, root));
    }
    writeOutputs(outputs, root);
    console.log(
      `Built ${outputs.length} exam companion PDFs across ${new Set(outputs.map((output) => output.subjectId)).size} subject(s).`
    );
    return outputs.length;
  } finally {
    fs.rmSync(tempRoot, { recursive: true, force: true });
  }
}
