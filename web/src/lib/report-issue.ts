/**
 * Question / content issue reporting → Google Forms.
 *
 * One public Google Form receives every report. Its field/entry mapping lives in
 * `REPORT_FORM_ENTRIES`; a subject may override the whole form via `REPORT_FORMS`
 * once it has its own form (see docs/content-pipeline/report-issue.md and
 * scripts/google-forms/create-report-form.gs).
 *
 * The dialog collects a short report; the question's identity (subject, id,
 * chapter, source paper, …) is attached automatically and mapped onto the
 * form's pre-filled fields. `submitReportDirect` POSTs to Google's
 * `formResponse` endpoint through a hidden iframe (no CORS preflight for form
 * navigations); `buildPrefillUrl` is the guaranteed fallback / verify path.
 */
import type { Question } from "./types";

/** The team-owned QB report form (published /d/e/ id). */
export const REPORT_FORM_ID =
  "1FAIpQLSdMB2A_CXWjCAEWCrMbpbtmwC0mjXWqf-c0VHSCtJ7IZJxeoA";

export const REPORT_FORM_BASE = `https://docs.google.com/forms/d/e/${REPORT_FORM_ID}/viewform`;

/** Google Form field entry ids (inspected from the live form 2026-12-31). */
export const REPORT_FORM_ENTRIES = {
  issueType: "420728898",
  description: "339180654",
  contactEmail: "1693089607",
  expectedAnswer: "516204141",
  steps: "1045256765",
  pageUrl: "1310355004",
  issueScope: "262924508",
  reportContext: "870485376",
  questionKey: "1324407974",
  examYear: "1322492601",
  lectureSlug: "1663496788",
  subject: "1875187629",
  mockExamDetails: "2133391675",
  deviceInfo: "2028731541",
  timestamp: "1290251978",
  /**
   * Dedicated visualizer context field ("Pre-filled: Visualizer details
   * (Optional)"). Entry id verified against the live form with
   * scripts/report-form/inspect-form.mjs on 2026-12-31 (form updated with
   * the two visualizer issue types + this field).
   */
  visualizerDetails: "871241119",
} as const;

/** Must match the form's "Issue Type" dropdown options exactly. */
export const ISSUE_TYPES = [
  "Wrong Answer Key/Incorrect Data",
  "Confusing/Incorrect Explanation",
  "Typo/Grammar Error",
  "Broken PDF/External Link",
  "Practice Mode Bug (Scoring/Skipping)",
  "User Interface (UI) or Layout Issue",
  "Other Technical Bug or Feedback",
  "Incorrect Code Example Explanation",
  "Code Example Preview/Run Issue",
  "Mock Exam Generation Issue",
] as const;

export type IssueType = (typeof ISSUE_TYPES)[number];

/**
 * Extra dropdown options offered only from visualizer pages. They must be
 * added to the live form's Issue Type list by
 * scripts/google-forms/update-form-for-visualizers.gs before deployment.
 */
export const VISUALIZER_ISSUE_TYPES = [
  "Visualizer Bug (Playback/Controls/Input)",
  "Visualizer Content Issue (Wrong Step or Explanation)",
] as const;

export type VisualizerIssueType = (typeof VISUALIZER_ISSUE_TYPES)[number];
export const VISUALIZER_CONTENT_TYPE: VisualizerIssueType = VISUALIZER_ISSUE_TYPES[1];

export const WRONG_ANSWER_TYPE: IssueType = ISSUE_TYPES[0];

export const BUG_ISSUE_TYPES: ReadonlySet<string> = new Set([
  "Practice Mode Bug (Scoring/Skipping)",
  "User Interface (UI) or Layout Issue",
  "Other Technical Bug or Feedback",
  "Code Example Preview/Run Issue",
  "Mock Exam Generation Issue",
  "Visualizer Bug (Playback/Controls/Input)",
]);

export interface ReportFormConfig {
  formId: string;
  /** Map of semantic field key → Google Form entry id. */
  entries: Record<string, string>;
  issueTypes: readonly string[];
}

export const DEFAULT_REPORT_FORM: ReportFormConfig = {
  formId: REPORT_FORM_ID,
  entries: { ...REPORT_FORM_ENTRIES },
  issueTypes: ISSUE_TYPES,
};

/**
 * Per-subject form overrides, keyed by subject id. New subjects reuse the
 * default form until a dedicated one is created; then add e.g.
 * `os: { formId: "...", entries: {...}, issueTypes: [...] }`.
 */
export const REPORT_FORMS: Partial<Record<string, ReportFormConfig>> = {};

export function getReportForm(subjectId?: string): ReportFormConfig {
  return (subjectId && REPORT_FORMS[subjectId]) || DEFAULT_REPORT_FORM;
}

/** Auto-attached visualizer snapshot captured when the report button is clicked. */
export interface VisualizerReportContext {
  /** Registry id, e.g. "os-cpu-scheduling" (or "visualizers-gallery"). */
  id: string;
  title?: string;
  chapterId?: string;
  /** 0-based current step index at click time. */
  stepIndex?: number;
  stepCount?: number;
  stepKind?: string;
  stepTitle?: string;
  speed?: number;
  status?: string;
}

export interface ReportTarget {
  subjectId: string;
  subjectName?: string;
  question?: Question;
  /** Override the page URL (defaults to the current location when opened). */
  pageUrl?: string;
  /** Optional generated-mock provenance. */
  mock?: { templateId?: string; seed?: number | string };
  /** Set for reports filed from a visualizer page/gallery. */
  visualizer?: VisualizerReportContext;
}

export interface ReportFormValues {
  issueType: IssueType | string;
  description: string;
  contactEmail?: string;
  expectedAnswer?: string;
  steps?: string;
}

export function collectDeviceInfo(): string {
  if (typeof navigator === "undefined" || typeof window === "undefined") return "unknown";
  return `${navigator.userAgent} | viewport ${window.innerWidth}×${window.innerHeight} | ${navigator.platform ?? ""}`;
}

/** Route key like `take:os`, `practice:coa:chapter:ch1`, `exam:os:midterm-2026`. */
export function deriveReportContext(pathname: string, subjectId?: string): string {
  const path = (pathname || "/").replace(/\/$/, "") || "/";
  const seg = path.split("/").filter(Boolean);
  if (path === "/") return "home";

  if (seg[0] === "subjects" && seg[1]) {
    const sid = seg[1];
    const rest = seg.slice(2);
    if (rest[0] === "practice") {
      return rest[1] ? `practice:${sid}:${rest[1]}${rest[2] ? `:${rest[2]}` : ""}` : `practice_hub:${sid}`;
    }
    if (rest[0] === "exams") return rest[1] ? `exam:${sid}:${rest[1]}` : `exams:${sid}`;
    if (rest[0] === "materials") return `material:${sid}${rest[1] ? `:${rest[1]}` : ""}`;
    if (rest[0] === "guides") return `guide:${sid}`;
    if (rest[0] === "mocks") return `mocks:${sid}`;
    if (rest[0] === "visualizers") return rest[1] ? `visualizer:${sid}:${rest[1]}` : `visualizers:${sid}`;
    return `workspace:${sid}`;
  }
  if (seg[0] === "take") return `take${subjectId ? `:${subjectId}` : ""}`;
  if (seg[0] === "results") return `results${subjectId ? `:${subjectId}` : ""}`;
  return "other";
}

/** Strip markdown noise for the plain-text context block. */
function plainText(md: string, max = 420): string {
  const text = md
    .replace(/```[\s\S]*?```/g, " [code block] ")
    .replace(/`([^`]+)`/g, "$1")
    .replace(/!\[[^\]]*\]\([^)]*\)/g, " [image] ")
    .replace(/\[([^\]]+)\]\([^)]*\)/g, "$1")
    .replace(/[*_#>]/g, "")
    .replace(/\s+/g, " ")
    .trim();
  return text.length > max ? `${text.slice(0, max - 1)}…` : text;
}

function appendContext(description: string, target: ReportTarget): string {
  const q = target.question;
  const lines = ["", "————— Auto-attached context (please keep) —————"];
  lines.push(`Subject: ${target.subjectName ?? target.subjectId} (${target.subjectId})`);
  if (q) {
    lines.push(`Question ID: ${q.id}`);
    lines.push(`Type / marks: ${q.type} · ${q.marks}`);
    lines.push(`Chapter / section: ${q.chapterId}${q.sectionId ? ` §${q.sectionId}` : ""}`);
    const src = q.source as
      | { type?: string; examRef?: string; filename?: string; examQuestion?: string; page?: number }
      | undefined;
    if (src) {
      const sourceParts = [
        src.examRef ?? src.type,
        src.examQuestion,
        src.filename,
        src.page ? `p.${src.page}` : undefined,
      ].filter(Boolean);
      if (sourceParts.length) lines.push(`Source: ${sourceParts.join(" · ")}`);
    }
    lines.push(`Question text: ${plainText(q.questionText)}`);
  }
  if (target.mock?.templateId || target.mock?.seed != null) {
    lines.push(`Mock: template=${target.mock.templateId ?? "?"}, seed=${target.mock.seed ?? "?"}`);
  }
  const viz = target.visualizer;
  if (viz) {
    lines.push(`Visualizer: ${viz.title ? `${viz.title} (${viz.id})` : viz.id}`);
    if (viz.chapterId) lines.push(`Visualizer chapter: ${viz.chapterId}`);
    if (viz.stepIndex != null) {
      const at = `step ${viz.stepIndex + 1}${viz.stepCount ? `/${viz.stepCount}` : ""}`;
      const what = [viz.stepKind, viz.stepTitle].filter(Boolean).join(" — ");
      lines.push(`Current step: ${at}${what ? ` (${what})` : ""}`);
    }
    if (viz.speed != null || viz.status) {
      lines.push(`Playback: speed=${viz.speed != null ? `${viz.speed}x` : "?"}, status=${viz.status ?? "?"}`);
    }
  }
  return `${description.trim()}\n${lines.join("\n")}`;
}

/** One-line visualizer context for the dedicated form field (once its entry id is wired). */
export function formatVisualizerDetails(target: ReportTarget): string {
  const viz = target.visualizer;
  if (!viz) return "";
  const parts = [viz.id];
  if (viz.chapterId) parts.push(viz.chapterId);
  if (viz.stepIndex != null) {
    const step = `step ${viz.stepIndex + 1}${viz.stepCount ? `/${viz.stepCount}` : ""}`;
    const what = [viz.stepKind, viz.stepTitle].filter(Boolean).join(" — ");
    parts.push(what ? `${step} (${what})` : step);
  }
  if (viz.speed != null) parts.push(`speed ${viz.speed}x`);
  if (viz.status) parts.push(viz.status);
  return parts.join(" | ");
}

export interface BuiltReport {
  form: ReportFormConfig;
  /** Map of bare entry id → value (Google expects `entry.<id>`). */
  fields: Record<string, string>;
  prefillUrl: string;
}

export function buildReport(target: ReportTarget, values: ReportFormValues): BuiltReport {
  const form = getReportForm(target.subjectId);
  const e = form.entries;
  const q = target.question;
  const pageUrl =
    target.pageUrl ?? (typeof window !== "undefined" ? window.location.href : "");
  const pathname = (() => {
    try {
      return new URL(pageUrl, "https://app.local").pathname;
    } catch {
      return "/";
    }
  })();

  const fields: Record<string, string> = {
    [e.issueType]: values.issueType,
    [e.description]: appendContext(values.description, target),
    [e.contactEmail]: values.contactEmail?.trim() ?? "",
    [e.expectedAnswer]: values.expectedAnswer?.trim() ?? "",
    [e.steps]: values.steps?.trim() ?? "",
    [e.pageUrl]: pageUrl,
    [e.issueScope]: q || target.visualizer ? "specific" : "general",
    [e.reportContext]: deriveReportContext(pathname, target.subjectId),
    [e.questionKey]: q?.id ?? target.visualizer?.id ?? "",
    [e.examYear]: (q?.source as { examRef?: string } | undefined)?.examRef ?? "",
    [e.lectureSlug]: q
      ? `${target.subjectId}/${q.chapterId}${q.sectionId ? `#${q.sectionId}` : ""}`
      : target.visualizer
        ? `${target.subjectId}/${target.visualizer.chapterId ?? "visualizers"}#${target.visualizer.id}`
        : target.subjectId,
    [e.subject]: target.subjectName ?? target.subjectId,
    [e.mockExamDetails]:
      target.mock?.templateId || target.mock?.seed != null
        ? `template=${target.mock.templateId ?? ""}, seed=${target.mock.seed ?? ""}`
        : "",
    [e.deviceInfo]: collectDeviceInfo(),
    [e.timestamp]: new Date().toISOString(),
  };
  // Dedicated field only once its entry id exists on the live form.
  if (e.visualizerDetails) {
    fields[e.visualizerDetails] = formatVisualizerDetails(target);
  }

  return { form, fields, prefillUrl: buildPrefillUrl(form, fields) };
}

export function buildPrefillUrl(form: ReportFormConfig, fields: Record<string, string>): string {
  const params = new URLSearchParams();
  params.set("usp", "pp_url");
  for (const [entryId, value] of Object.entries(fields)) {
    if (value) params.set(`entry.${entryId}`, value);
  }
  return `https://docs.google.com/forms/d/e/${form.formId}/viewform?${params.toString()}`;
}

/**
 * Deliver the report straight to Google via a hidden form POST. The response
 * is cross-origin and unreadable, so callers show an optimistic success state
 * and keep `prefillUrl` as the verifiable fallback.
 */
export function submitReportDirect(form: ReportFormConfig, fields: Record<string, string>): void {
  if (typeof document === "undefined") return;
  const iframeName = "qb-report-hidden-frame";
  let iframe = document.querySelector<HTMLIFrameElement>(`iframe[name="${iframeName}"]`);
  if (!iframe) {
    iframe = document.createElement("iframe");
    iframe.name = iframeName;
    iframe.title = "report submission";
    iframe.style.display = "none";
    iframe.setAttribute("aria-hidden", "true");
    document.body.appendChild(iframe);
  }

  const formEl = document.createElement("form");
  formEl.method = "POST";
  formEl.action = `https://docs.google.com/forms/d/e/${form.formId}/formResponse`;
  formEl.target = iframeName;
  formEl.style.display = "none";

  for (const [entryId, value] of Object.entries(fields)) {
    if (!value) continue;
    const input = document.createElement("input");
    input.type = "hidden";
    input.name = `entry.${entryId}`;
    input.value = value;
    formEl.appendChild(input);
  }
  // NOTE: do not add an input named "submit" — it shadows form.submit().
  document.body.appendChild(formEl);
  formEl.submit();
  window.setTimeout(() => formEl.remove(), 4000);
}
