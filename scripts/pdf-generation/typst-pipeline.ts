#!/usr/bin/env node
/**
 * Typst PDF generation pipeline for Visual Study Guides.
 * Converts Typst source files to PDF for publication in the app.
 */

import * as fs from "fs";
import * as path from "path";
import { execSync } from "child_process";

const ROOT = process.cwd();
const TYPST_SRC_DIR = path.join(ROOT, "scripts", "study-guide-generation", "typst");
// Build output lives with the dataset; web/scripts/sync-content.mjs copies it into the app.
const OUT_DIR = path.join(ROOT, "data", "study-guides", "coa", "pdfs");

function checkTypst(): boolean {
  try {
    execSync("typst --version", { stdio: "pipe" });
    return true;
  } catch {
    return false;
  }
}

function generateGuide(guideId: string): void {
  const sourceFile = path.join(TYPST_SRC_DIR, `${guideId}.typ`);
  const outFile = path.join(OUT_DIR, `${guideId}.pdf`);

  if (!fs.existsSync(sourceFile)) {
    console.error(`Typst source not found: ${sourceFile}`);
    process.exit(1);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });

  try {
    execSync(`typst compile "${sourceFile}" "${outFile}"`, {
      stdio: "inherit",
    });
    console.log(`Generated: ${outFile}`);
  } catch (err) {
    console.error(`Failed to compile ${guideId}:`, err);
    process.exit(1);
  }
}

function main() {
  if (!checkTypst()) {
    console.error("Typst is not installed. Install from https://typst.app/");
    console.error("Then run: npx tsx scripts/pdf-generation/typst-pipeline.ts <guide-id>");
    process.exit(1);
  }

  const guideId = process.argv[2];
  if (!guideId) {
    const guides = fs.readdirSync(TYPST_SRC_DIR).filter((f) => f.endsWith(".typ"));
    console.log("Available study guides:");
    guides.forEach((g) => console.log(`  - ${g.replace(".typ", "")}`));
    console.log("\nUsage: npx tsx scripts/pdf-generation/typst-pipeline.ts <guide-id>");
    process.exit(1);
  }

  generateGuide(guideId);
}

main();
