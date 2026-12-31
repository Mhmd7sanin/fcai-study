/**
 * Google Apps Script — UPDATE the live FCAI Study report form for visualizers.
 *
 * Run this ONCE (as the account that owns the existing form) after deploying
 * the visualizer report buttons. It is idempotent — safe to re-run:
 *
 *   1. Adds the two visualizer options to the existing "Issue Type"
 *      dropdown (keeping the original ten, in order):
 *        - Visualizer Bug (Playback/Controls/Input)
 *        - Visualizer Content Issue (Wrong Step or Explanation)
 *   2. Adds ONE new auto-filled field if missing:
 *        "Pre-filled: Visualizer details (Optional)"
 *      (visualizer id | chapter | current step | speed | status)
 *   3. Makes sure responses are accepted.
 *
 * How to run:
 *   1. Open https://script.google.com → New project (any project owned by
 *      the form's Google account works; a project bound to the form via
 *      Extensions → Apps Script also works).
 *   2. Paste this whole file.
 *   3. Replace FORM_REF below with the form's EDIT url or edit id
 *      (…/forms/d/<EDIT_ID>/edit from the form editor address bar).
 *      Do NOT use the published /d/e/ id here — FormApp.openById needs the
 *      edit id (openByUrl accepts either).
 *   4. Select `updateFormForVisualizers` → Run; approve the prompt.
 *   5. Check the Logs for "DONE".
 *   6. Send the repo maintainer the published URL printed in the logs.
 *      They run, from the repo root:
 *        node scripts/report-form/inspect-form.mjs "<published-url>"
 *      and paste the printed `visualizerDetails` entry id into
 *      `REPORT_FORM_ENTRIES` in web/src/lib/report-issue.ts
 *      (the Issue Type entry id does NOT change; verify it anyway).
 *
 * Until step 6 lands, visualizer reports still work end-to-end: the full
 * visualizer/step context rides in the description block, Report Context
 * (visualizer:<subject>:<viz-id>) and Lecture Slug fields.
 */

const FORM_REF = "PASTE_THE_EDIT_URL_OR_ID_HERE";

const BASE_ISSUE_TYPES = [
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
];

const VISUALIZER_ISSUE_TYPES = [
  "Visualizer Bug (Playback/Controls/Input)",
  "Visualizer Content Issue (Wrong Step or Explanation)",
];

const VISUALIZER_DETAILS_TITLE = "Pre-filled: Visualizer details (Optional)";

function openFormByRef_() {
  const ref = String(FORM_REF).trim();
  if (/^https?:\/\//.test(ref)) return FormApp.openByUrl(ref);
  return FormApp.openById(ref);
}

function updateFormForVisualizers() {
  const form = openFormByRef_();
  form.setAcceptingResponses(true);
  form.setCollectEmail(false);
  form.setLimitOneResponsePerUser(false);

  // 1) Issue Type dropdown: original ten + the two visualizer options.
  const issueItem = form.getItems().find((item) => item.getTitle() === "Issue Type");
  if (!issueItem) {
    Logger.log("STOP: no 'Issue Type' question found on this form — is FORM_REF the right form?");
    return;
  }
  const wanted = [...BASE_ISSUE_TYPES, ...VISUALIZER_ISSUE_TYPES];
  const listItem = issueItem.asListItem();
  listItem.setChoices(wanted.map((t) => listItem.createChoice(t)));

  // 2) Dedicated auto-filled visualizer context field (add once).
  const hasDetails = form.getItems().some((item) => item.getTitle() === VISUALIZER_DETAILS_TITLE);
  if (!hasDetails) {
    form.addTextItem()
      .setTitle(VISUALIZER_DETAILS_TITLE)
      .setHelpText("Filled automatically by the website: visualizer id | chapter | current step | speed | status.");
  }

  Logger.log("DONE — Issue Type now has " + wanted.length + " options; visualizer details field present: " + !hasDetails ? "added" : "already existed");
  Logger.log("EDIT_URL: " + form.getEditUrl());
  let published = "";
  try { published = form.getPublishedUrl(); } catch (e) { published = ""; }
  Logger.log("PUBLISHED_URL: " + published);
  Logger.log('NEXT (in repo): node scripts/report-form/inspect-form.mjs "' + (published || FORM_REF) + '"');
}
