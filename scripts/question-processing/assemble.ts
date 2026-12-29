#!/usr/bin/env node
/**
 * Assembles question banks from part files, for any subject.
 *
 * For each subject (one `<subjectId>` argument, or every available subject
 * that has a parts directory) this merges every
 * `data/questions/<id>/parts/*.json` file into
 * `data/questions/<id>/bank.json` (sorted by question id, bank version taken
 * from the subject record), then runs the validator in bank mode with
 * --coverage for that subject.
 *
 * Usage:  npx tsx scripts/question-processing/assemble.ts [subjectId]
 */
import * as fs from "node:fs";
import * as path from "node:path";
import { QuestionBankSchema } from "../shared/schema";

const ROOT = process.cwd();
const DATA = path.join(ROOT, "data");

function readJson(p: string): any {
  return JSON.parse(fs.readFileSync(p, "utf8"));
}

function subjectIdsWithParts(): string[] {
  const dir = path.join(DATA, "subjects");
  return fs
    .readdirSync(dir)
    .filter((f) => f.endsWith(".subject.json"))
    .map((f) => readJson(path.join(dir, f)))
    .filter((s) => s.status === "available")
    .map((s) => s.id as string)
    .filter((id) => fs.existsSync(path.join(DATA, "questions", id, "parts")));
}

function assembleSubject(subjectId: string) {
  const partsDir = path.join(DATA, "questions", subjectId, "parts");
  const bankPath = path.join(DATA, "questions", subjectId, "bank.json");
  const subject = readJson(path.join(DATA, "subjects", `${subjectId}.subject.json`));

  if (!fs.existsSync(partsDir)) {
    console.error(`Parts directory not found: ${partsDir}`);
    process.exit(1);
  }
  const files = fs.readdirSync(partsDir).filter((f) => f.endsWith(".json")).sort();
  if (files.length === 0) {
    console.error(`No part files found in ${partsDir}`);
    process.exit(1);
  }

  const all = [] as unknown[];
  const idToFile = new Map<string, string>();
  for (const file of files) {
    const raw = JSON.parse(fs.readFileSync(path.join(partsDir, file), "utf8"));
    const questions = Array.isArray(raw) ? raw : raw.questions;
    if (!Array.isArray(questions)) {
      console.error(`${file}: expected an array of questions`);
      process.exit(1);
    }
    for (const q of questions) {
      const id = (q as { id?: string })?.id;
      if (!id) {
        console.error(`${file}: found a question without an id`);
        process.exit(1);
      }
      const prev = idToFile.get(id);
      if (prev) {
        console.error(`duplicate question id ${id} in ${prev} and ${file}`);
        process.exit(1);
      }
      idToFile.set(id, file);
      all.push(q);
    }
  }
  all.sort((a, b) =>
    String((a as { id: string }).id).localeCompare((b as { id: string }).id)
  );

  const bank = {
    subjectId,
    version: subject.questionBankVersion,
    generatedAt: new Date().toISOString(),
    questions: all,
  };
  const parsed = QuestionBankSchema.safeParse(bank);
  if (!parsed.success) {
    console.error(`[${subjectId}] Assembled bank failed envelope validation:`);
    for (const issue of parsed.error.issues) {
      console.error(`  - ${issue.path.join(".") || "(root)"}: ${issue.message}`);
    }
    process.exit(1);
  }

  fs.mkdirSync(path.dirname(bankPath), { recursive: true });
  fs.writeFileSync(bankPath, JSON.stringify(bank, null, 2) + "\n");
  console.log(
    `[${subjectId}] Assembled ${all.length} questions from ${files.length} part files -> ${path.relative(ROOT, bankPath)}`
  );

  const tsxCli = path.join(ROOT, "node_modules", "tsx", "dist", "cli.mjs");
  const validator = path.join(ROOT, "scripts", "question-processing", "validate.ts");
  const code = require("node:child_process").spawnSync(
    process.execPath,
    [tsxCli, validator, bankPath, "--coverage", `--subject=${subjectId}`],
    { stdio: "inherit", cwd: ROOT }
  ).status;
  if (code !== 0) process.exit(code ?? 1);
}

function main() {
  const arg = process.argv.slice(2).find((a) => !a.startsWith("--"));
  const ids = arg ? [arg] : subjectIdsWithParts();
  if (ids.length === 0) {
    console.error("No available subject with a parts directory found.");
    process.exit(1);
  }
  for (const id of ids) assembleSubject(id);
}

main();
