#!/usr/bin/env node
/**
 * Inspect a public Google Form and print its field titles + prefill entry IDs.
 *
 * Usage:
 *   node scripts/report-form/inspect-form.mjs [formIdOrUrl]
 *
 * Defaults to the shared QB report form. After creating a dedicated form with
 * scripts/google-forms/create-report-form.gs, pass its id or /viewform URL here
 * and paste the printed ENTRIES block into web/src/lib/report-issue.ts
 * (DEFAULT_REPORT_FORM.entries or REPORT_FORMS[subject].entries).
 */

// Defaults to the team-owned FCAI Study report form (same id as
// REPORT_FORM_ID in web/src/lib/report-issue.ts).
const arg = process.argv[2] ?? "1FAIpQLSdMB2A_CXWjCAEWCrMbpbtmwC0mjXWqf-c0VHSCtJ7IZJxeoA";
function extractFormId(input) {
  const published = input.match(/\/d\/e\/([A-Za-z0-9_-]+)/);
  if (published) return { id: published[1], url: input.split("?")[0] };
  const edit = input.match(/\/d\/([A-Za-z0-9_-]+)/);
  if (edit) return { id: edit[1], url: `https://docs.google.com/forms/d/e/${edit[1]}/viewform` };
  return { id: input, url: `https://docs.google.com/forms/d/e/${input}/viewform` };
}
const { id: formId, url } = extractFormId(arg);

const res = await fetch(url, { redirect: "follow" });
if (!res.ok) {
  console.error(`Fetch failed: ${res.status} ${res.statusText}`);
  process.exit(1);
}
const html = await res.text();
const marker = "FB_PUBLIC_LOAD_DATA_ = ";
const start = html.indexOf(marker);
if (start < 0) {
  console.error("FB_PUBLIC_LOAD_DATA_ not found — is the form public?");
  process.exit(1);
}

const jsonStart = start + marker.length;
let depth = 0;
let inStr = false;
let esc = false;
let end = -1;
for (let i = jsonStart; i < html.length; i++) {
  const c = html[i];
  if (inStr) {
    if (esc) esc = false;
    else if (c === "\\") esc = true;
    else if (c === '"') inStr = false;
    continue;
  }
  if (c === '"') inStr = true;
  else if (c === "[") depth++;
  else if (c === "]") {
    depth--;
    if (depth === 0) {
      end = i + 1;
      break;
    }
  }
}

const data = JSON.parse(html.slice(jsonStart, end));
const formTitle = data[1]?.[0] ?? "(untitled)";
const fields = data[1]?.[1] ?? [];

console.log(`\nForm: ${formTitle}`);
console.log(`ID:   ${formId}\n`);
const entries = {};
for (const f of fields) {
  const title = f[1];
  const entry = f[4]?.[0]?.[0];
  const choices = f[4]?.[0]?.[1];
  console.log(`- ${title}`);
  console.log(`  entry: ${entry ?? "(none)"}`);
  if (Array.isArray(choices)) {
    const labels = choices.map((c) => c[0]).filter(Boolean);
    if (labels.length) {
      console.log(`  choices (${labels.length}): ${labels.join(" | ")}`);
    }
  }
  if (entry) {
    const key = title
      .toLowerCase()
      .replace(/[^a-z0-9]+(.)/g, (_, c) => c.toUpperCase())
      .replace(/[^a-zA-Z0-9]/g, "");
    entries[key] = String(entry);
  }
}

console.log("\n// Paste-ready entry map (verify keys against report-issue.ts):");
console.log("export const REPORT_FORM_ENTRIES = {");
for (const [k, v] of Object.entries(entries)) console.log(`  ${k}: "${v}",`);
console.log("} as const;");
