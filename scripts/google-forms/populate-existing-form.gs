/**
 * Google Apps Script — populate the QB report form the team already created.
 *
 * It opens YOUR form by id and adds every field the website sends, with the
 * exact titles the repo's entry map expects. Run this ONCE as the Google
 * account that owns the form.
 *
 * How to run:
 *  1. Open https://script.google.com → New project.
 *  2. Paste this file (replace the placeholder FORM_ID below if needed).
 *  3. Select `populateReportForm` → Run; approve the permissions prompt.
 *  4. Check the Logs for "DONE".
 *  5. In the Google Form editor → Settings → Responses:
 *       - turn ON "Accepting responses"
 *       - set "Who can respond" to **Anyone with the link**
 *         (turn OFF "Restrict to users in <your org>" if present),
 *     otherwise the website's anonymous reporters get a Google login wall.
 *  6. Tell the repo maintainer the form is ready; they run:
 *       node scripts/report-form/inspect-form.mjs "<published-url>"
 *     and paste the printed entry ids into web/src/lib/report-issue.ts.
 *
 * Idempotent: if an "Issue Type" question already exists it stops instead of
 * duplicating fields. To rebuild from scratch, empty the form manually first.
 */

// Use the form's EDIT URL (…/forms/d/<EDIT_ID>/edit) from the form editor's
// address bar, or just the <EDIT_ID>. The published /d/e/<ID>/viewform id is
// a DIFFERENT id on newer forms and makes FormApp.openById throw
// "The given item ID is invalid."
const FORM_REF = "PASTE_THE_EDIT_URL_OR_ID_HERE";

function openReportForm_() {
  const ref = String(FORM_REF).trim();
  if (/^https?:\/\//.test(ref)) return FormApp.openByUrl(ref);
  return FormApp.openById(ref);
}

const ISSUE_TYPES = [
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
  "Visualizer Bug (Playback/Controls/Input)",
  "Visualizer Content Issue (Wrong Step or Explanation)",
];

function populateReportForm() {
  const form = openReportForm_();
  form.setTitle("FCAI Study · Content Issue Reports");
  form.setDescription(
    "Issue reports submitted from the FCAI Study question bank. Question context is attached automatically by the website."
  );
  form.setAcceptingResponses(true);
  form.setCollectEmail(false);
  form.setLimitOneResponsePerUser(false);

  const existing = form.getItems();
  const already = existing.some(
    (item) => item.getTitle() === "Issue Type" || item.getTitle() === "Detailed Description of the Issue"
  );
  if (already) {
    Logger.log("Form already populated — no changes made. FORM_REF=" + FORM_REF);
    return;
  }

  // Remove the default / leftover items from a brand-new form (highest index first).
  for (let i = existing.length - 1; i >= 0; i--) {
    form.deleteItem(i);
  }

  // createChoice() is a method on the ListItem, not on Form.
  const issueType = form.addListItem().setTitle("Issue Type").setRequired(true);
  issueType.setChoices(ISSUE_TYPES.map((t) => issueType.createChoice(t)));

  form.addParagraphTextItem().setTitle("Detailed Description of the Issue").setRequired(true);
  form.addTextItem().setTitle("Contact Email (Optional)").setRequired(false);
  form.addParagraphTextItem().setTitle("Expected Correct Answer or Result (Optional)");
  form.addParagraphTextItem().setTitle("Steps to Reproduce (Optional)");

  // --- Auto-filled context (plain text; prefill + direct POST both work) ---
  form.addTextItem().setTitle("Pre-filled: Current Page URL");
  form.addTextItem().setTitle("Pre-filled: Issue Scope (general|specific)");
  form.addTextItem().setTitle("Pre-filled: Report Context");
  form.addTextItem().setTitle("Pre-filled: Question Key/ID (Optional)");
  form.addTextItem().setTitle("Pre-filled: Exam Year (Optional)");
  form.addTextItem().setTitle("Pre-filled: Lecture Slug (Optional)");
  form.addTextItem().setTitle("Pre-filled: Mock exam details (Optional)");
  form.addTextItem().setTitle("Pre-filled: Device Information");
  form.addTextItem().setTitle("Pre-filled: Timestamp");
  form.addTextItem().setTitle("Pre-filled: Visualizer details (Optional)");

  Logger.log("DONE — populated " + form.getItems().length + " fields.");
  Logger.log("EDIT_URL: " + form.getEditUrl());
  let published = "";
  try { published = form.getPublishedUrl(); } catch (e) { published = ""; }
  Logger.log("PUBLISHED_URL: " + published);
  Logger.log("NEXT: node scripts/report-form/inspect-form.mjs \"" + (published || FORM_REF) + "\"");
}
