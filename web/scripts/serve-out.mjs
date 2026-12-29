// Minimal static file server for the exported `out/` directory.
// Used by Playwright E2E to exercise the real static export (no Next server).
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { extname, join, resolve, sep } from "node:path";

const ROOT = resolve(process.cwd(), "out");
const PORT = Number(process.env.PORT ?? 3100);
const HOST = "127.0.0.1";

const TYPES = {
  ".html": "text/html; charset=utf-8",
  ".txt": "text/plain; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".mjs": "text/javascript; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".json": "application/json; charset=utf-8",
  ".svg": "image/svg+xml",
  ".png": "image/png",
  ".jpg": "image/jpeg",
  ".jpeg": "image/jpeg",
  ".webp": "image/webp",
  ".ico": "image/x-icon",
  ".pdf": "application/pdf",
  ".wasm": "application/wasm",
  ".woff": "font/woff",
  ".woff2": "font/woff2",
  ".map": "application/json",
};

async function readIfFile(file) {
  try {
    return await readFile(file);
  } catch {
    return null;
  }
}

async function resolveFile(pathname) {
  const safe = resolve(join(ROOT, pathname));
  if (safe !== ROOT && !safe.startsWith(ROOT + sep)) return { status: 403, body: null };
  const candidates = pathname.endsWith("/")
    ? [join(safe, "index.html")]
    : [safe, join(safe, "index.html"), `${safe}.html`];
  for (const candidate of candidates) {
    const body = await readIfFile(candidate);
    if (body) return { status: 200, body, file: candidate };
  }
  return { status: 404, body: await readIfFile(join(ROOT, "404.html")) };
}

const server = createServer(async (req, res) => {
  try {
    const url = new URL(req.url ?? "/", `http://${HOST}:${PORT}`);
    let pathname;
    try {
      pathname = decodeURIComponent(url.pathname);
    } catch {
      res.writeHead(400).end("Bad request");
      return;
    }
    const { status, body, file } = await resolveFile(pathname);
    if (!body) {
      res.writeHead(status, { "content-type": "text/plain; charset=utf-8" });
      res.end(status === 404 ? "Not found" : "Forbidden");
      return;
    }
    const type = TYPES[extname(file ?? pathname)] ?? "application/octet-stream";
    res.writeHead(status, { "content-type": type, "cache-control": "no-cache" });
    res.end(body);
  } catch (err) {
    console.error(err);
    res.writeHead(500, { "content-type": "text/plain; charset=utf-8" });
    res.end("Server error");
  }
});

server.listen(PORT, HOST, () => {
  console.log(`Serving ${ROOT} at http://${HOST}:${PORT}`);
});
