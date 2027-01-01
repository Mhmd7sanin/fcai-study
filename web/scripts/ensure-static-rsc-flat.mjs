#!/usr/bin/env node
/**
 * Compatibility step for `next build` static exports (Next 16.5.x, Turbopack).
 *
 * The client router fetches a dynamic route's RSC page payload using the flat
 * segment filename produced by `convertSegmentPathToStaticExportFilename`:
 *
 *   __next.subjects.$d$id.guides.$d$guideId.__PAGE__.txt
 *
 * On some platforms the exporter instead writes that payload as nested
 * directories inside the concrete route folder:
 *
 *   __next.subjects/$d$id/guides/$d$guideId/__PAGE__.txt
 *
 * A plain static host then 404s on client-side navigation to [param] routes
 * (full page loads still work because index.html/index.txt exist). This script
 * copies every nested __PAGE__.txt to the flat name the router requests, in
 * the same route directory. It is idempotent and a no-op when the exporter
 * already emitted flat files.
 */
import { copyFile, readdir, stat } from "node:fs/promises";
import { basename, join, relative, sep } from "node:path";

const ROOT = join(process.cwd(), "out");

async function* walk(dir) {
  let entries;
  try {
    entries = await readdir(dir, { withFileTypes: true });
  } catch {
    return;
  }
  for (const entry of entries) {
    const full = join(dir, entry.name);
    if (entry.isDirectory()) {
      yield* walk(full);
    } else if (entry.isFile()) {
      yield full;
    }
  }
}

let copied = 0;
let skipped = 0;

for await (const file of walk(ROOT)) {
  if (basename(file) !== "__PAGE__.txt") continue;

  const rel = relative(ROOT, file).split(sep);
  const marker = rel.findIndex((part) => part.startsWith("__next."));
  if (marker === -1) continue;

  const routeDir = join(ROOT, ...rel.slice(0, marker));
  const flatName = rel.slice(marker).join(".");
  const destination = join(routeDir, flatName);

  try {
    const info = await stat(destination);
    if (info.isFile()) {
      skipped += 1;
      continue;
    }
  } catch {
    // Destination does not exist yet — copy below.
  }

  await copyFile(file, destination);
  copied += 1;
}

console.log(
  `Static RSC flat payloads: ${copied} created, ${skipped} already present.`
);
