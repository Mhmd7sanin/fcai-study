// Copies the PDF engine asset (PDFium WASM) from node_modules into public/
// so the static export can serve it alongside the app.
import { existsSync, copyFileSync, mkdirSync } from "node:fs";
import { join } from "node:path";

const root = process.cwd();
const publicDir = join(root, "public");

mkdirSync(publicDir, { recursive: true });

const assets = [
  { from: "node_modules/@embedpdf/pdfium/dist/pdfium.wasm", to: "pdfium.wasm" },
];

for (const { from, to } of assets) {
  if (existsSync(from)) {
    copyFileSync(from, join(publicDir, to));
    console.log(`Copied ${from} → public/${to}`);
  } else {
    console.warn(`Not found: ${from}`);
  }
}
