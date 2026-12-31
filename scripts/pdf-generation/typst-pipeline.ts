#!/usr/bin/env node
/**
 * Typst PDF generation pipeline for Visual Study Guides.
 * Converts Typst source files to PDF for publication in the app.
 *
 * Usage: npx tsx scripts/pdf-generation/typst-pipeline.ts <guide-id>
 * The owning subject is discovered from data/study-guides/<subject>/index.json,
 * so guide ids must be listed in their subject's guides index before building.
 */

import * as fs from "fs";
import * as path from "path";
import { execSync } from "child_process";

const ROOT = process.cwd();
const TYPST_SRC_DIR = path.join(ROOT, "scripts", "study-guide-generation", "typst");
const GUIDES_ROOT = path.join(ROOT, "data", "study-guides");

function checkTypst(): boolean {
  try {
    execSync("typst --version", { stdio: "pipe" });
    return true;
  } catch {
    return false;
  }
}

/** Which subject's dataset owns this guide id (also selects its pdfs/ folder and pdfUrl). */
function subjectForGuide(guideId: string): string {
  if (fs.existsSync(GUIDES_ROOT)) {
    for (const subject of fs.readdirSync(GUIDES_ROOT)) {
      const indexPath = path.join(GUIDES_ROOT, subject, "index.json");
      if (!fs.existsSync(indexPath)) continue;
      try {
        const index = JSON.parse(fs.readFileSync(indexPath, "utf8"));
        if ((index.guides ?? []).some((g: { id: string }) => g.id === guideId)) return subject;
      } catch {
        // ignore malformed indexes — validation reports them
      }
    }
  }
  // Not listed in any index yet: OS guides are prefixed "os-", CAO guides are not.
  return guideId.startsWith("os-") ? "os" : "coa";
}

function generateGuide(guideId: string): void {
  const subject = subjectForGuide(guideId);
  const sourceFile = path.join(TYPST_SRC_DIR, subject, `${guideId}.typ`);
  const outDir = path.join(GUIDES_ROOT, subject, "pdfs");
  const outFile = path.join(outDir, `${guideId}.pdf`);

  if (!fs.existsSync(sourceFile)) {
    console.error(`Typst source not found: ${sourceFile}`);
    process.exit(1);
  }
  fs.mkdirSync(outDir, { recursive: true });

  try {
    execSync(`typst compile --root "${TYPST_SRC_DIR}" "${sourceFile}" "${outFile}"`, {
      stdio: "inherit",
    });
    console.log(`Generated: ${outFile} (subject: ${subject})`);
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
