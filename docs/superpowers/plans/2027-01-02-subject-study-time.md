# Subject Study Time — Implementation Plan

**Design:** `docs/superpowers/specs/2027-01-02-subject-study-time-design.md`  
**Status:** Complete; implementation verified  
**Owner constraint:** Do not commit or push without explicit permission.

## Workstreams

### A. Global subject timer and persistence

Own the single timer, route attribution, storage integration, and timer tests.

1. Read `web/AGENTS.md` and the relevant installed Next.js docs under
   `web/node_modules/next/dist/docs/` before editing any Next.js code.
2. Add one root-level client tracker that follows route changes and owns one
   active subject timer at a time.
3. Resolve the subject from `/subjects/<id>/...`; resolve `/take` from its
   session record and `/results` from its result record in IndexedDB. Home and
   unresolved routes have no subject key.
4. Persist a separate `subject:<subjectId>` total using the existing local
   study-time persistence/fallback strategy; retain per-PDF keys and behavior.
5. Pause/flush on hidden, blur, pagehide, freeze, route/subject change, and
   unmount; resume on visible focus/pageshow/resume per the existing PDF timer
   behavior. Do not add idle detection.
6. Extend erase-all to clear subject totals with PDF totals. Do not change
   backup or IndexedDB schema.
7. Provide a low-overhead same-tab update mechanism and a reusable
   subject-time display/hook; expose the interface to workstream B before it
   wires the UI.
8. Add unit coverage for timer lifecycle, route attribution, top-level
   attempt/review resolution, storage fallback, and clear-all.

### B. Home and subject landing UI

Own `SubjectCard`, the subject landing page, and display-specific tests.

1. Read `web/AGENTS.md` and relevant installed Next.js docs before editing
   routes/components.
2. Add the subject-time display to available subject cards on the home page and
   to the subject landing page.
3. Render saved totals after mount to avoid hydration mismatch; use the reusable
   display interface from workstream A so active time can refresh in the
   current subject.
4. Keep it visually secondary, accessible, and concise; preserve the current
   subject-card layout.
5. Add component tests for initial state, formatted saved total, and live
   refresh.

### C. Documentation and end-to-end verification

Own documentation and E2E test files only.

1. Document what counts as subject time, foreground/visible pause semantics,
   local-only storage, route attribution, home-page exclusion, clear-all, and
   the distinction from per-PDF and exam-attempt time.
2. Add Playwright coverage for visible accumulation and pause/resume after
   hidden/blurred states, plus the `/take` and `/results` attribution paths.
3. Verify the subject total appears on the home card and subject landing page.
4. Do not claim strict OS-level foreground detection beyond the existing
   visibility and blur/focus event behavior.

## Integration and verification

After workstreams finish, inspect the combined diff for overlapping or
unrelated changes. Then run, in dependency order:

1. `cd web && npm run lint`
2. `cd web && npm run typecheck`
3. `cd web && npm test`
4. Root `npm test`
5. `cd web && npm run build`
6. `cd web && npm run test:e2e`
7. Review the home and subject landing screens and confirm attempt/review
   time is attributed to the correct subject.

Keep the previous per-PDF timer tests passing. Do not commit or push.

## Verification outcome

- Root question/content validation passed with zero errors or warnings.
- Web lint, typecheck, static build, and E2E passed (18/18).
- Web unit tests pass 152/152 with file parallelism disabled. The default
  parallel run still hits a 5-second timeout in the existing practice-mode
  `question-card` test; this was also observed before subject-time changes.
  No test-runner configuration was changed.
