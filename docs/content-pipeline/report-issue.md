# Question issue reports → Google Forms

Users report bad questions (wrong key, confusing explanation, typo, broken link,
UI bug) from the question card (practice / simulation) and from each result
review item. The dialog attaches the question identity automatically and sends
the report to a Google Form.

## Architecture (subject-scalable)

```
QuestionCard / QuestionReview
  └─ <ReportIssueControl question={q}/>        components/report/report-issue-control.tsx
       └─ <ReportIssueDialog target={…}/>      components/report/report-issue-dialog.tsx
            └─ buildReport() / submitReportDirect() / buildPrefillUrl()
                                               lib/report-issue.ts
```

- **One shared form today.** `DEFAULT_REPORT_FORM` in `web/src/lib/report-issue.ts`
  holds the form id + the 16 `entry.*` ids (verified against the live form).
- **Per-subject forms later.** Add an override in `REPORT_FORMS`:
  ```ts
  REPORT_FORMS.os = { formId: "…", entries: { … }, issueTypes: […] };
  ```
  `getReportForm(subjectId)` picks the override or the default — no component
  changes needed when a new subject is added.
- The form's **Issue Type dropdown options must match `ISSUE_TYPES`** exactly.
  If the form is edited, re-run the inspector and update the entry map.

## What gets attached automatically

| Form field | Source |
|---|---|
| Issue Type / Description / Email / Expected answer / Steps | Dialog inputs (conditional fields by issue type) |
| Question Key/ID | `question.id` (e.g. `os-ch8-001`) |
| Issue Scope | `specific` from a question, else `general` |
| Report Context | Route key: `take:os`, `results:coa`, `practice:os:chapter:ch8`, `exam:os:midterm-2026`, … |
| Exam Year | `question.source.examRef` (e.g. `final-2024`) |
| Lecture Slug | `<subject>/<chapter>#<section>` (e.g. `os/ch8#8.1`) |
| Current Page URL | `window.location.href` |
| Device Information | user agent + viewport |
| Timestamp | ISO time at submit |
| Mock exam details | template + seed when provided |

The description also receives a plain-text context block (subject, id, type,
marks, chapter/section, source paper/page, question excerpt) so the response
sheet is readable even without parsing the pre-filled columns.

## Submission behaviour

1. **Direct (default):** the dialog POSTs `entry.*` fields to
   `https://docs.google.com/forms/d/e/<id>/formResponse` through a hidden
   iframe (`submitReportDirect`). Form navigations are not blocked by CORS;
   the response is cross-origin so success is shown optimistically.
2. **Fallback / verify:** the success screen offers the fully pre-filled
   `viewform?usp=pp_url&…` URL (`buildPrefillUrl`) — the user can open it and
   press Google's Submit if the direct POST was blocked.

> Reports land in the Google account that owns the form. The wired form is the
> team-owned **FCAI Study · Content Issue Reports** form
> (`1FAIpQLSdMB2A_…xeoA`, created 2026-12-31). The reference project's form id
> (`1FAIpQLSc_xJ6…QaA`) is only used as the schema reference. If the form is
> ever recreated, re-run the inspector and update `REPORT_FORM_ID` +
> `REPORT_FORM_ENTRIES` in `lib/report-issue.ts`.

## Create / populate the team's own form (no Google API access from the repo)

This environment has **no Google account/OAuth access**, so forms cannot be
created or edited directly from here. Two Apps Script paths run by the form
owner:

1. **Populate an existing blank form:** paste
   [`scripts/google-forms/populate-existing-form.gs`](../../scripts/google-forms/populate-existing-form.gs)
   into <https://script.google.com>, confirm `FORM_ID`, run `populateReportForm`.
   It adds all 14 fields (idempotent) to the form the team created.
2. **Create a new form:** run
   [`scripts/google-forms/create-report-form.gs`](../../scripts/google-forms/create-report-form.gs)
   (`createReportForm`).

**Required sharing setting:** in the form editor → Settings → Responses →
"Who can respond" must be **Anyone with the link** (turn off org-only
restriction). A restricted form returns 401/login-redirect to anonymous
reporters and the inspector.

Then map the new entry ids:

```bash
node scripts/report-form/inspect-form.mjs "<published-url-or-id>"
```

Paste the printed map into `DEFAULT_REPORT_FORM.entries` (or a
`REPORT_FORMS[subject]` override), keeping `ISSUE_TYPES` in sync with the
dropdown choices.

## Visualizer reports (same form)

Every visualizer page has a **Report visualizer issue** button (and the
visualizers gallery has one in its header). It reuses this exact dialog/form:

- `<VisualizerReportControl>` (`components/report/visualizer-report-control.tsx`)
  snapshots the target at click time: `visualizer.id`, title, `chapterId`,
  current step (`stepIndex`/`stepCount`, step kind + title), playback `speed`
  and `status`, plus subject name and the page URL (added by `buildReport`).
- `ReportTarget.visualizer` (`lib/report-issue.ts`) carries that snapshot;
  `deriveReportContext` emits `visualizer:<subject>:<viz-id>` (gallery:
  `visualizers:<subject>`); `Issue Scope = specific`; Lecture Slug =
  `<subject>/<chapter>#<viz-id>`; the description gets a visualizer context
  block; `formatVisualizerDetails()` produces the one-line dedicated-field value.
- The dialog offers the two visualizer issue types first:
  `Visualizer Bug (Playback/Controls/Input)` (shows Steps to reproduce) and
  `Visualizer Content Issue (Wrong Step or Explanation)` (shows Expected…).

**Live form status (updated 2026-12-31):** the owner added the two visualizer
issue types and the details field to the existing form
(`1FAIpQLSdMB2A_…xeoA`, edit id `1EVepPmtyZ2ak_osY0edTyl_ey_a1kEZPDZH0A50Zq8k`).
Inspector verification: all 15 prior entry ids unchanged; Issue Type now has
12 choices; **`Pre-filled: Visualizer details (Optional)` = entry `871241119`**,
already wired into `REPORT_FORM_ENTRIES.visualizerDetails`.

For a *future* form, the same update is scripted:

1. Form owner opens <https://script.google.com>, pastes
   [`scripts/google-forms/update-form-for-visualizers.gs`](../../scripts/google-forms/update-form-for-visualizers.gs),
   sets `FORM_REF` to the form's **edit** URL/id, and runs
   `updateFormForVisualizers` (idempotent: updates the Issue Type choices to
   10 + 2, adds `Pre-filled: Visualizer details (Optional)` if missing).
2. Maintainer runs from the repo root:
   `node scripts/report-form/inspect-form.mjs "<published-url-from-logs>"`
3. Paste the printed `visualizerDetails` entry id into `REPORT_FORM_ENTRIES`
   in `web/src/lib/report-issue.ts`; verify the other entry ids too.

New forms created from `create-report-form.gs` / `populate-existing-form.gs`
already include both visualizer types and the details field.

## Testing

- `web/src/tests/report-issue.test.ts` — field mapping, context derivation,
  prefill URL, per-subject override, visualizer target mapping (pure logic).
- `web/src/tests/visualizer-report-control.test.tsx` — button opens the shared
  dialog with the visualizer/step chips and visualizer-first issue types.
- The dialog's direct POST should be verified once in a browser with the
  `formResponse` request intercepted or against a test form.
