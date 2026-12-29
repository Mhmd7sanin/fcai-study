#!/usr/bin/env node
/**
 * Content inventory script — Step 1 of ingestion pipeline.
 * Lists all files under subjects/<subjectId>/, records type, size and page count.
 *
 * Usage: npm run inventory [-- <subject-id>]   (default: coa)
 */
import * as fs from "node:fs";
import * as path from "node:path";
import { PDFDocument } from "pdf-lib";

const ROOT = process.cwd();
const CONTENT_DIR = path.join(ROOT, "subjects");
const OUT_DIR = path.join(ROOT, "data", "manifests");

interface FileInfo {
  filename: string;
  relativePath: string;
  size: number;
  mimeType: string;
  pageCount?: number;
  type: "pdf" | "image" | "text" | "other";
}

const MIME: Record<string, string> = {
  ".pdf": "application/pdf",
  ".jpg": "image/jpeg",
  ".jpeg": "image/jpeg",
  ".png": "image/png",
  ".txt": "text/plain",
  ".md": "text/markdown",
};

function getType(mime: string): FileInfo["type"] {
  if (mime === "application/pdf") return "pdf";
  if (mime.startsWith("image/")) return "image";
  if (mime.startsWith("text/")) return "text";
  return "other";
}

/** Page count via pdf-lib; null when the file is not a readable PDF (e.g. an image scan). */
async function getPdfPageCount(filepath: string): Promise<number | null> {
  try {
    const doc = await PDFDocument.load(fs.readFileSync(filepath), { ignoreEncryption: true });
    return doc.getPageCount();
  } catch {
    return null;
  }
}

async function inventory(subjectId: string): Promise<FileInfo[]> {
  const subjectDir = path.join(CONTENT_DIR, subjectId);
  if (!fs.existsSync(subjectDir)) {
    console.error(`Subject directory not found: ${subjectDir}`);
    process.exit(1);
  }

  const files: { fullPath: string; relativePath: string }[] = [];
  (function walk(dir: string, prefix = "") {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
      const fullPath = path.join(dir, entry.name);
      const relativePath = path.join(prefix, entry.name);
      if (entry.isDirectory()) walk(fullPath, relativePath);
      else files.push({ fullPath, relativePath });
    }
  })(subjectDir);

  files.sort((a, b) => a.relativePath.localeCompare(b.relativePath));

  const results: FileInfo[] = [];
  for (const { fullPath, relativePath } of files) {
    const stat = fs.statSync(fullPath);
    const mime = MIME[path.extname(fullPath).toLowerCase()] ?? "application/octet-stream";
    const info: FileInfo = {
      filename: path.basename(fullPath),
      relativePath,
      size: stat.size,
      mimeType: mime,
      type: getType(mime),
    };
    if (info.type === "pdf") {
      const pages = await getPdfPageCount(fullPath);
      if (pages != null) info.pageCount = pages;
    }
    results.push(info);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const outFile = path.join(OUT_DIR, `inventory-${subjectId}.json`);
  fs.writeFileSync(outFile, JSON.stringify(results, null, 2) + "\n");

  const byType: Record<string, number> = {};
  for (const f of results) byType[f.type] = (byType[f.type] ?? 0) + 1;
  console.log(`Inventory complete: ${results.length} files in ${subjectId}`);
  console.log(`Output: ${path.relative(ROOT, outFile)}`);
  console.log("By type:", byType);
  return results;
}

const subjectId = process.argv[2] || "coa";
inventory(subjectId);
