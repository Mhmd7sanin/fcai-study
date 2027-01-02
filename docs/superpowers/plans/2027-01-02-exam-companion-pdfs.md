# Exam Companion PDFs — Implementation Plan

**Design:** `docs/superpowers/specs/2027-01-02-exam-companion-pdfs-design.md`  
**Status:** Complete; implementation verified  
**Owner constraint:** Do not commit or push without explicit permission.

## Workstreams

### A. Typst generation pipeline and document quality

Own the generator, Typst source/layout, generator tests, and generated PDFs.

1. Inspect repository instructions and available Typst tooling before changes.
2. Add a root `build:exam-companions` command and a dedicated pipeline that:
   - Scans all available subjects and indexed exams.
   - Loads canonical banks and validates exam references.
   - Resolves historical questions in index order.
   - Resolves fixed seeded mocks through the same deterministic generator used
     by the app; share/extract generation logic rather than copying it.
   - Emits one safely named Typst document/PDF per exam at the approved path.
3. Implement a GFM-to-Typst adapter preserving question text, model answers,
   explanations, code, tables, math, links, answer keys, marking schemes,
   common mistakes, and source notes. Escape content and reject unsupported
   constructs rather than silently omitting them.
4. Implement readable Typst layouts with explicit whitespace between question
   blocks and between prompt, answer, and explanation sections. Keep headings
   with their content where practical; add navigation/bookmarks and page
   numbers.
5. Add Typst versions of all visual presets/fences reached by the OS and COA
   indexed exams. Test every currently used preset and structured diagram.
6. Generate outputs and a manifest with per-exam source fingerprints so stale
   or missing files can be detected.
7. Add automated tests for exam resolution, question order, mock determinism,
   Markdown conversion/escaping, answer rendering, whitespace/layout hooks, and
   diagram parsing.

### B. Site wiring, static publishing, and validation

Own web UI/routes/sync, validators, and app-level tests.

1. Read `web/AGENTS.md` and relevant installed Next.js documentation under
   `web/node_modules/next/dist/docs/` before editing Next.js code.
2. Add a shared companion-URL helper using
   `/content/<subject>/exam-companions/<exam-id>.pdf`.
3. Add a **Questions & answers PDF** action to the shared exam setup sidebar;
   retain **View original paper** unchanged and put the two actions beside one
   another when both exist. Fixed seeded mocks get the new action too.
4. Ensure historical and mock setup routes use the same exam ID and mock paper
   resolution as the PDF generator.
5. Extend `web/scripts/sync-content.mjs` to publish canonical companion PDFs
   into `web/public/content/`.
6. Extend content validation to fail for missing or stale expected artifacts
   and invalid manifest references; keep normal web/deployment builds free of
   a Typst CLI dependency.
7. Add Vitest and Playwright coverage for OS/COA historical and fixed-mock
   links, PDF URL/file availability, and original-paper link preservation.

### C. Architecture and authoring instructions

Own documentation files only.

1. Document the output convention, source of truth, generator command,
   validation, static sync, and future-subject onboarding.
2. Clarify that every indexed historical exam and fixed seeded mock receives a
   generated PDF, while arbitrary browser-created mocks do not.
3. Explain provenance labeling, diagram support, stale artifact handling, and
   that deployment does not compile Typst.
4. Link the new workflow from the existing content-pipeline and architecture
   entry points without duplicating the full procedure.

## Integration and verification

After the workstreams finish, inspect the combined diff and confirm no
overlapping edits or unrelated changes. Then run, in dependency order:

1. `npm run build:exam-companions`
2. `npm run validate:questions`
3. `npm run validate:content`
4. Root `npm test`
5. In `web/`: `npm run lint`, `npm run typecheck`, `npm test`, `npm run build`,
   then `npm run test:e2e`
6. Inspect generated PDFs: 27 expected files for current OS/COA records; check
   representative short and long papers, question/answer/explanation order,
   visible whitespace, page breaks, tables/code/math, and named/structured
   diagrams. Confirm PDF metadata/manifest and all public URLs.

Do not commit or push. Report any checks that cannot run because required
tooling (especially Typst or a browser) is unavailable.

## Verification outcome

- All 27 current OS/COA companion PDFs and manifests were rebuilt.
- Companion generator tests: 11/11 passed; content/question validators passed
  with zero errors or warnings.
- Web lint, typecheck, static build, and E2E passed (18/18).
- Web unit tests pass 152/152 with file parallelism disabled. The default
  parallel run still hits a 5-second timeout in the existing practice-mode
  `question-card` test; the same timeout was observed before this work. No
  test-runner configuration was changed.
- Representative regenerated pages were visually checked for wide tables,
  source-note spacing, question heading placement, fractional marks, and
  thousands separators in math.
