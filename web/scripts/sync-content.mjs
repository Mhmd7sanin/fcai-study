#!/usr/bin/env node
/**
 * Syncs canonical repository content (data/ + subjects/) into the web app.
 *
 *   data/subjects/*.subject.json          -> src/content/subjects.json
 *   data/materials/<id>/index.json        -> src/content/<id>/materials.json
 *   data/exams/<id>/index.json            -> src/content/<id>/exams.json
 *   data/exam-companions/<id>/pdfs/*.pdf  -> public/content/<id>/exam-companions/...
 *   data/study-guides/<id>/index.json     -> src/content/<id>/guides.json
 *   data/questions/<id>/bank.json         -> src/content/<id>/questions.json
 *   subject raw files (materials.url)     -> public/content/<id>/originals/...
 *   data/study-guides/<id>/pdfs/*.pdf     -> public/content/<id>/study-guides/...
 *   src/content/index.ts                  -> auto-generated typed registry
 *
 * Nothing in src/content or public/content is committed: this script is the
 * single source of truth and runs before dev / build / test.
 */
import {
  copyFileSync,
  existsSync,
  mkdirSync,
  readdirSync,
  readFileSync,
  rmSync,
  statSync,
  writeFileSync,
} from "node:fs";
import { dirname, join, resolve } from "node:path";

const webRoot = process.cwd();
const repoRoot = resolve(webRoot, "..");
const dataDir = join(repoRoot, "data");
const subjectsDir = join(repoRoot, "subjects");
const contentOut = join(webRoot, "src", "content");
const publicOut = join(webRoot, "public");

const errors = [];

function readJson(p) {
  return JSON.parse(readFileSync(p, "utf8"));
}
function writeJson(p, obj) {
  mkdirSync(dirname(p), { recursive: true });
  writeFileSync(p, JSON.stringify(obj, null, 2) + "\n");
}
function parseSubjectFile(p) {
  try {
    return readJson(p);
  } catch (e) {
    errors.push(`${p}: invalid JSON (${e.message})`);
    return null;
  }
}

rmSync(contentOut, { recursive: true, force: true });
rmSync(join(publicOut, "content"), { recursive: true, force: true });

const subjectFiles = readdirSync(join(dataDir, "subjects"))
  .filter((f) => f.endsWith(".subject.json"))
  .sort();
const subjects = subjectFiles
  .map((f) => parseSubjectFile(join(dataDir, "subjects", f)))
  .filter(Boolean)
  .sort((a, b) => a.order - b.order);
writeJson(join(contentOut, "subjects.json"), subjects);

const registry = { materials: {}, exams: {}, guides: {}, banks: {} };

for (const subject of subjects) {
  const id = subject.id;
  const subjectRaw = join(subjectsDir, id);

  // --- Materials + original files -----------------------------------------
  const matIndexPath = join(dataDir, "materials", id, "index.json");
  if (existsSync(matIndexPath)) {
    const index = readJson(matIndexPath);
    writeJson(join(contentOut, id, "materials.json"), index);
    registry.materials[id] = true;
    for (const m of index.materials) {
      if (!m.url || (m.kind !== "pdf" && m.kind !== "image")) continue;
      if (!m.sourceFile) {
        errors.push(`material ${id}/${m.id}: missing sourceFile`);
        continue;
      }
      const src = resolve(subjectRaw, m.sourceFile);
      const dest = join(publicOut, m.url.replace(/^\//, ""));
      if (!existsSync(src)) {
        errors.push(`material ${id}/${m.id}: source not found: ${src}`);
        continue;
      }
      mkdirSync(dirname(dest), { recursive: true });
      copyFileSync(src, dest);
    }
  }

  // --- Exams ----------------------------------------------------------------
  const examIndexPath = join(dataDir, "exams", id, "index.json");
  if (existsSync(examIndexPath)) {
    const examIndex = readJson(examIndexPath);
    writeJson(join(contentOut, id, "exams.json"), examIndex);
    registry.exams[id] = true;

    const fixedExams = (examIndex.exams ?? []).filter(
      (exam) => exam.group === "midterm" || exam.group === "final" || exam.group === "mock"
    );
    for (const exam of fixedExams) {
      const file = `${exam.id}.pdf`;
      const source = join(dataDir, "exam-companions", id, "pdfs", file);
      const dest = join(publicOut, "content", id, "exam-companions", file);
      if (!existsSync(source)) {
        errors.push(`exam companion ${id}/${exam.id}: PDF not found: ${source}`);
        continue;
      }
      mkdirSync(dirname(dest), { recursive: true });
      copyFileSync(source, dest);
    }
  }

  // --- Study guides --------------------------------------------------------
  const guideIndexPath = join(dataDir, "study-guides", id, "index.json");
  if (existsSync(guideIndexPath)) {
    const guides = readJson(guideIndexPath);
    writeJson(join(contentOut, id, "guides.json"), guides);
    registry.guides[id] = true;
    const pdfsDir = join(dataDir, "study-guides", id, "pdfs");
    if (existsSync(pdfsDir)) {
      for (const f of readdirSync(pdfsDir).filter((x) => x.endsWith(".pdf"))) {
        const dest = join(publicOut, "content", id, "study-guides", f);
        mkdirSync(dirname(dest), { recursive: true });
        copyFileSync(join(pdfsDir, f), dest);
      }
    } else {
      errors.push(`study guides for ${id}: pdfs directory missing`);
    }
    for (const g of guides.guides ?? []) {
      const file = (g.pdfUrl ?? "").split("/").pop();
      const dest = join(publicOut, "content", id, "study-guides", file ?? "");
      if (!file || !existsSync(dest)) {
        errors.push(`study guide ${id}/${g.id}: pdf not found for ${g.pdfUrl}`);
      }
    }
  }

  // --- Question bank --------------------------------------------------------
  const bankPath = join(dataDir, "questions", id, "bank.json");
  if (existsSync(bankPath)) {
    writeJson(join(contentOut, id, "questions.json"), readJson(bankPath));
    registry.banks[id] = true;
  }
}

// --- Typed content registry --------------------------------------------------
const lines = [
  "/* AUTO-GENERATED by web/scripts/sync-content.mjs — do not edit. */",
  'import subjects from "./subjects.json";',
];
const mapEntries = { materials: [], exams: [], guides: [], banks: [] };
for (const id of Object.keys(registry.materials)) {
  lines.push(`import ${id}Materials from "./${id}/materials.json";`);
  mapEntries.materials.push(`${id}: ${id}Materials`);
}
for (const id of Object.keys(registry.exams)) {
  lines.push(`import ${id}Exams from "./${id}/exams.json";`);
  mapEntries.exams.push(`${id}: ${id}Exams`);
}
for (const id of Object.keys(registry.guides)) {
  lines.push(`import ${id}Guides from "./${id}/guides.json";`);
  mapEntries.guides.push(`${id}: ${id}Guides`);
}
for (const id of Object.keys(registry.banks)) {
  lines.push(`import ${id}Bank from "./${id}/questions.json";`);
  mapEntries.banks.push(`${id}: ${id}Bank`);
}
lines.push("");
lines.push("export const content = {");
lines.push("  subjects,");
lines.push(`  materials: { ${mapEntries.materials.join(", ")} },`);
lines.push(`  exams: { ${mapEntries.exams.join(", ")} },`);
lines.push(`  guides: { ${mapEntries.guides.join(", ")} },`);
lines.push(`  banks: { ${mapEntries.banks.join(", ")} },`);
lines.push("} as const;");
lines.push("");
writeFileSync(join(contentOut, "index.ts"), lines.join("\n"));

if (errors.length) {
  console.error("Content sync FAILED:");
  for (const e of errors) console.error("  x " + e);
  process.exit(1);
}
const copiedOriginals = [];
for (const s of subjects) {
  copiedOriginals.push(s.id);
}
console.log(
  `Synced ${subjects.length} subject(s) [${copiedOriginals.join(", ")}] -> src/content + public/content`
);
void statSync;
