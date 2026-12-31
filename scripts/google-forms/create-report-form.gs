/**
 * Google Apps Script — create a dedicated "FCAI Study · Content Issue Reports"
 * form in YOUR Google account (the only way to own the responses).
 *
 * How to run:
 *  1. Open https://script.google.com → New project.
 *  2. Paste this whole file, name it create-report-form.gs.
 *  3. Select `createReportForm` in the function dropdown and press Run.
 *     (Authorize the one-time Google permissions prompt.)
 *  4. Open the Executions / Logger output (View → Logs) and copy:
 *       - the published /viewform URL (this is the form id)
 *       - the edit URL (to review responses and add collaborators)
 *  5. From the repo run:
 *       node scripts/report-form/inspect-form.mjs <published-url-or-id>
 *     then paste the printed entry ids into
 *       web/src/lib/report-issue.ts  (DEFAULT_REPORT_FORM or REPORT_FORMS[subject]).
 *
 * The field titles below intentionally match the shared form so the entry map
 * in report-issue.ts stays conceptually identical. Adding/removing questions
 * changes entry ids — always re-run the inspector after editing the form.
 */
function createReportForm() {
  const form = FormApp.create("FCAI Study · Content Issue Reports")
    .setDescription(
      "Reports submitted from the FCAI Study question bank. Question context is attached automatically by the site."
    )
    .setCollectEmail(false)
    .setLimitOneResponsePerUser(false)
    .setAllowResponseEdits(false);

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

  // createChoice() is a method on the ListItem, not on Form.
  const issueType = form.addListItem().setTitle("Issue Type").setRequired(true);
  issueType.setChoices(ISSUE_TYPES.map((t) => issueType.createChoice(t)));

  form.addParagraphTextItem().setTitle("Detailed Description of the Issue").setRequired(true);
  form.addTextItem().setTitle("Contact Email (Optional)").setRequired(false);
  form.addParagraphTextItem().setTitle("Expected Correct Answer or Result (Optional)");
  form.addParagraphTextItem().setTitle("Steps to Reproduce (Optional)");

  // --- Auto-filled context (kept as plain text so prefill + direct POST work) ---
  form.addTextItem().setTitle("Pre-filled: Current Page URL");
  form.addTextItem().setTitle("Pre-filled: Issue Scope (general|specific)");
  form.addTextItem().setTitle("Pre-filled: Report Context");
  form.addTextItem().setTitle("Pre-filled: Question Key/ID (Optional)");
  form.addTextItem().setTitle("Pre-filled: Exam Year (Optional)");
  form.addTextItem().setTitle("Pre-filled: Lecture Slug (Optional)");
  form.addTextItem().setTitle("Pre-filled: Subject (Optional)");
  form.addTextItem().setTitle("Pre-filled: Mock exam details (Optional)");
  form.addTextItem().setTitle("Pre-filled: Device Information");
  form.addTextItem().setTitle("Pre-filled: Timestamp");
  form.addTextItem().setTitle("Pre-filled: Visualizer details (Optional)");

  const formId = form.getId();
  // getPublishedUrl() returns the public /d/e/... link when available; otherwise
  // open the form → Send → copy the link and pass that URL to the inspector.
  let publishedUrl = "";
  try { publishedUrl = form.getPublishedUrl(); } catch (e) { publishedUrl = ""; }
  Logger.log("FORM_ID (edit): " + formId);
  Logger.log("PUBLISHED_URL: " + publishedUrl);
  Logger.log("EDIT_URL: " + form.getEditUrl());
  Logger.log("Next: node scripts/report-form/inspect-form.mjs \"" + (publishedUrl || formId) + "\"");
}
