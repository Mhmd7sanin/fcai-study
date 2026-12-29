#!/usr/bin/env node
/**
 * Assembles the CAO question bank from part files.
 *
 * Merges every `data/questions/coa/parts/*.json` file into a single
 * `data/questions/coa/bank.json` (sorted by question id), then runs the
 * validator in bank mode with --coverage so the whole-pipeline integrity
 * checks (exam refs, mock eligibility, section coverage) run against the
 * assembled bank.
 *
 * Usage:  npx tsx scripts/question-processing/assemble.ts
 */
import * as fs from "node:fs";
import * as path from "node:path";
import { QuestionBankSchema } from "../shared/schema";

const ROOT = process.cwd();
const DATA = path.join(ROOT, "data");
const PARTS_DIR = path.join(DATA, "questions", "coa", "parts");
const BANK_PATH = path.join(DATA, "questions", "coa", "bank.json");

const SUBJECT_ID = "coa";
const BANK_VERSION = 2;

function main() {
  if (!fs.existsSync(PARTS_DIR)) {
    console.error(`Parts directory not found: ${PARTS_DIR}`);
    process.exit(1);
  }

  const files = fs
    .readdirSync(PARTS_DIR)
    .filter((f) => f.endsWith(".json"))
    .sort();

  if (files.length === 0) {
    console.error(`No part files found in ${PARTS_DIR}`);
    process.exit(1);
  }

  const all = [] as unknown[];
  const idToFile = new Map<string, string>();

  for (const file of files) {
    const raw = JSON.parse(fs.readFileSync(path.join(PARTS_DIR, file), "utf8"));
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
    subjectId: SUBJECT_ID,
    version: BANK_VERSION,
    generatedAt: new Date().toISOString(),
    questions: all,
  };

  const parsed = QuestionBankSchema.safeParse(bank);
  if (!parsed.success) {
    console.error("Assembled bank failed envelope validation:");
    for (const issue of parsed.error.issues) {
      console.error(`  - ${issue.path.join(".") || "(root)"}: ${issue.message}`);
    }
    process.exit(1);
  }

  fs.mkdirSync(path.dirname(BANK_PATH), { recursive: true });
  fs.writeFileSync(BANK_PATH, JSON.stringify(bank, null, 2) + "\n");
  console.log(
    `Assembled ${all.length} questions from ${files.length} part files -> ${path.relative(
      ROOT,
      BANK_PATH
    )}`
  );

  // Run the full bank-mode validator with coverage matrix.
  const tsxCli = path.join(ROOT, "node_modules", "tsx", "dist", "cli.mjs");
  const validator = path.join(ROOT, "scripts", "question-processing", "validate.ts");
  try {
    const code = require("node:child_process")
      .spawnSync(process.execPath, [tsxCli, validator, "--coverage"], {
        stdio: "inherit",
        cwd: ROOT,
      })
      .status;
    if (code !== 0) process.exit(code ?? 1);
  } catch {
    console.error("Could not run the validator; run manually:");
    console.error("  npx tsx scripts/question-processing/validate.ts --coverage");
    process.exit(1);
  }
}

main();
