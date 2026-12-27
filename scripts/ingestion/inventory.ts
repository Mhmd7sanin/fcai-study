#!/usr/bin/env node
/**
 * Content inventory script — Step 1 of ingestion pipeline.
 * Lists all files under content/<subject>/, records type, size, page count.
 */

import * as fs from "fs";
import * as path from "path";

const ROOT = process.cwd();
const CONTENT_DIR = path.join(ROOT, "content");
const OUT_DIR = path.join(ROOT, "data", "manifests");

interface FileInfo {
  filename: string;
  relativePath: string;
  size: number;
  mimeType: string;
  pageCount?: number;
  type: "pdf" | "image" | "text" | "other";
}

function getMimeType(filepath: string): string {
  const ext = path.extname(filepath).toLowerCase();
  const mimeMap: Record<string, string> = {
    ".pdf": "application/pdf",
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".png": "image/png",
    ".txt": "text/plain",
    ".md": "text/markdown",
  };
  return mimeMap[ext] || "application/octet-stream";
}

function getType(mime: string): "pdf" | "image" | "text" | "other" {
  if (mime === "application/pdf") return "pdf";
  if (mime.startsWith("image/")) return "image";
  if (mime.startsWith("text/")) return "text";
  return "other";
}

function getPdfPageCount(filepath: string): number | undefined {
  try {
    // In production, use pdf.js to count pages. For now, return undefined.
    return undefined;
  } catch {
    return undefined;
  }
}

function inventory(subjectId: string): FileInfo[] {
  const subjectDir = path.join(CONTENT_DIR, subjectId);
  if (!fs.existsSync(subjectDir)) {
    console.error(`Subject directory not found: ${subjectDir}`);
    process.exit(1);
  }

  const results: FileInfo[] = [];

  function walk(dir: string, relativePrefix: string = "") {
    const entries = fs.readdirSync(dir, { withFileTypes: true });
    for (const entry of entries) {
      const fullPath = path.join(dir, entry.name);
      const relativePath = path.join(relativePrefix, entry.name);
      if (entry.isDirectory()) {
        walk(fullPath, relativePath);
      } else {
        const stat = fs.statSync(fullPath);
        const mime = getMimeType(fullPath);
        const info: FileInfo = {
          filename: entry.name,
          relativePath,
          size: stat.size,
          mimeType: mime,
          type: getType(mime),
        };
        if (info.type === "pdf") {
          info.pageCount = getPdfPageCount(fullPath);
        }
        results.push(info);
      }
    }
  }

  walk(subjectDir);

  // Sort by relative path
  results.sort((a, b) => a.relativePath.localeCompare(b.relativePath));

  // Write output
  fs.mkdirSync(OUT_DIR, { recursive: true });
  const outFile = path.join(OUT_DIR, `inventory-${subjectId}.json`);
  fs.writeFileSync(outFile, JSON.stringify(results, null, 2));

  console.log(`Inventory complete: ${results.length} files in ${subjectId}`);
  console.log(`Output: ${outFile}`);

  // Summary by type
  const byType = results.reduce(
    (acc, f) => {
      acc[f.type] = (acc[f.type] || 0) + 1;
      return acc;
    },
    {} as Record<string, number>,
  );
  console.log("By type:", byType);

  return results;
}

const subjectId = process.argv[2] || "computer-architecture";
inventory(subjectId);
