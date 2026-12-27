import { existsSync, mkdirSync, readdirSync, statSync } from "node:fs";
import { join } from "node:path";

const root = process.cwd();
const dataDir = join(root, "..", "data");
const publicDir = join(root, "public");

function copyRecursive(src, dest) {
  mkdirSync(dest, { recursive: true });
  for (const entry of readdirSync(src)) {
    const srcPath = join(src, entry);
    const destPath = join(dest, entry);
    if (statSync(srcPath).isDirectory()) {
      copyRecursive(srcPath, destPath);
    } else {
      import { copyFileSync } from "node:fs";
      copyFileSync(srcPath, destPath);
    }
  }
}

if (existsSync(dataDir)) {
  copyRecursive(dataDir, join(publicDir, "data"));
  console.log("Synced data/ → public/data/");
} else {
  console.log("No data/ directory found — skipping sync");
}
