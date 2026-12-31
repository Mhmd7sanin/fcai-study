# Testing Strategy

**Project:** FCAI Study — Professor-Based Exam Preparation & Study Platform
**Date:** 2026-12-29
**Status:** Implemented — 50 unit/integration/component tests + 4 Playwright E2E specs, all passing

---

## 1. Test Pyramid

| Layer | Tool | Location | Count |
|---|---|---|---|
| Content schema & semantic validation | tsx scripts + Zod | `scripts/question-processing/validate.ts`, `scripts/validation/validate-content.ts` | 126 questions, all datasets |
| Unit (pure logic) | Vitest 4 + jsdom | `web/src/tests/*.test.ts` | grade 5, session 9, mocks 6 |
| Integration (Dexie + backup + content) | Vitest + fake-indexeddb | `web/src/tests/db.test.ts`, `content.test.ts` | 8 + 13 |
| Component (UI behaviour) | Vitest + Testing Library + user-event | `question-card.test.tsx` (4), `markdown-diagrams.test.tsx` (5) | 9 |
| End-to-end (real browser, static export) | Playwright 1.66 (Chromium) | `web/e2e/app.spec.ts` | 4 |
| Lint / types / build | ESLint (`--max-warnings 0`), `tsc --noEmit`, `next build` | CI | — |

Commands:

```bash
# root
npm test                     # validate:questions + validate:content
npm run validate:questions
npm run validate:content
npm run coverage

# web
npm run lint
npm run typecheck            # pretypecheck runs sync
npm test                     # pretest runs sync; vitest run
npm run test:e2e             # pretest:e2e builds; playwright test
```

---

## 2. Unit & Integration Setup

- `web/vitest.config.mts`: `environment: "jsdom"`, `setupFiles: ["src/tests/setup.ts"]`,
  alias `@` → `web/src`.
- `web/src/tests/setup.ts`: imports `@testing-library/jest-dom/vitest`, `fake-indexeddb/auto`,
  polyfills `structuredClone` for jsdom.
- DB tests construct `new QbDatabase(name)` with a unique name per test so each suite gets a
  fresh IndexedDB and exercises the real Dexie schema/migration path.
- Component tests render `QuestionCard` (through a small typing harness for the controlled
  textarea) and assert accessible roles/labels — not implementation details.

### What each suite covers

| Suite | Coverage highlights |
|---|---|
| `grade.test.ts` | Exact-set grading for MCQ/MSQ/T-F; answer status & marks; `summarize` (score, percent 3/22 → 14%, pending essays, empty set); `timingStats` (total, avg, fastest, slowest) |
| `session.test.ts` | Deadline only for timed simulations; select/toggle/lock; per-question timing across navigation; flags; pause freezes clock and extends deadline; practice never expires; rehydrate excludes closed-tab time; `completeSession` immutable snapshot; timed cap |
| `mocks.test.ts` | Determinism for seed+template+scope; seed changes paper; predefined seeds reproduce; chapter/lecture pools restricted; scope labels; `pickActiveSession` matching |
| `db.test.ts` | Session store/find/discard; submit → result snapshot + progress updated once; pending essays; saved toggle; generated papers/settings CRUD; backup export → wipe → merge restore; replace mode; malformed/incompatible backup rejected |
| `content.test.ts` | `coa` and `os` available; unique well-formed questions; every chapter has questions; historical exams reference existing ids; mock templates + seeded mocks; materials have valid categories/files; one guide per chapter with `.pdf` |
| `question-card.test.tsx` | MCQ practice pick → check → locked, correct feedback + explanation; MSQ simulation toggle + flag; essay typing → reveal model answer → self-assess; simulation hides model answers |
| `markdown-diagrams.test.tsx` | Diagram fences render: OS/COA named presets with captions, `gantt` segments, `memmap` bars, `bits` field values; ordinary code fences stay code; unknown visuals show a fallback |

---

## 3. End-to-End (Playwright)

`web/playwright.config.ts`: Chromium Desktop, workers 1, baseURL `http://127.0.0.1:3100`,
`webServer: node scripts/serve-out.mjs` (serves the real `web/out/` static export), trace on
first retry, screenshot on failure, `retries: 1` in CI, HTML reporter in CI.

| Spec | Flow |
|---|---|
| 1. Home & workspace | Home `FCAI Study` heading, CAO and OS cards available (no "Coming soon"), backup dialog open/close, enter CAO workspace, sidebar nav visible |
| 2. Historical midterm simulation | Start `midterm-2026-p1` simulation → type essay answer → wait autosave → **reload** (answer persists, 1 of 4) → Submit dialog "1 of 4 questions answered" → results `0 of 22 marks`, pending essay banner → self-assess **Partially correct** → `3 of 22 marks`, pending cleared → Save question 1 (aria-pressed) → exam history shows `3/22 · 14%` → Open review → Saved questions → Practice this question → exit via Save & exit → workspace |
| 3. Practice mode | Chapter 1 scope page → Start practice → "Question 1 of 27" → MCQ answer → Check answer → "Correct — 1 mark awarded", options disabled, explanation visible → leave → single essay "Practice" → type → Reveal model answer → Full marks → "Recorded: … 8 / 8" |
| 4. Seeded mock | Mocks page → seed 1001 → "Full subject · 6 questions" → Start simulation (120 min) → generated mock title + timer → Pause → "Attempt paused" → **reload** stays paused → Resume → "Question 1 of 6" → leave (Save & exit) → "Your generated papers" lists seed 1001 and Simulation button |

`pretest:e2e` runs `npm run build` so E2E always tests fresh content (sync) and the current
code; the build also validates `generateStaticParams` for every route.

---

## 4. Critical Scenarios (prompt §17) → Coverage Map

| Scenario | Where verified |
|---|---|
| Start a midterm | E2E 2 |
| Answer a question | E2E 2 (essay), E2E 3 (MCQ/essay), component tests |
| Check the answer | E2E 3, `question-card.test.tsx` |
| Navigate to next question | `session.test.ts` timing/navigation, E2E counters |
| Refresh the page | E2E 2 (answer persists), E2E 4 (paused persists) |
| Resume the examination | E2E 4 (pause → reload → resume) |
| Verify the saved answer | E2E 2 (`toHaveValue(answer)` after reload) |
| Verify the timer | E2E 4 timer visible; `session.test.ts` deadline/pause/expiry, capped time |
| Finish the examination | E2E 2/3 submit; `db.test.ts` submit → snapshot |
| Open the results | E2E 2/3 (`/results/?resultId=`) |
| Review incorrect questions | E2E 2 (partial self-assessment, score changes), `question-review.tsx` (no dedicated unit test) |
| Reopen the completed examination | E2E 2 (attempt history → Open review) |
| Historical result unchanged | `session.test.ts` snapshot copy; `db.test.ts` result record; results read only stored snapshot |
| Same for simulation & generated exams | E2E 2 (simulation), E2E 4 (generated mock), unit tests cover both modes |

### Content failure scenarios

| Scenario | Guard |
|---|---|
| Missing PDF / corrupted PDF | `validate:content` fails on missing file; unreadable PDF produces a warning and is never assumed valid |
| Missing question explanation | Zod `min(10)` error in `validate:questions` |
| Invalid answer references | Validator checks correct ids against option ids; optionExplanations keys match options |
| Duplicate question IDs | `assemble.ts` aborts; validator errors on duplicate ids/text |
| Incorrect chapter/section references | Validator checks chapter, lecture, section membership and excluded sections |
| Missing source pages / locators | Source locator rule; page > material page count error; `content.test.ts` re-checks |
| Missing study-guide sections | Coverage-matrix section rules + per-guide coverage notes; missing chapter guide warns in `validate:content` |
| Invalid diagrams / unavailable external images | No external images anywhere; Typst compile fails on bad refs |
| Missing mock slot eligibility | Validator requires an eligible essay (≥ 5 marks, topic match) per template slot |

---

## 5. CI Pipeline (`.github/workflows/ci.yml`)

```text
content job:  checkout → Node 22 → npm ci (root) → validate:questions → validate:content
web job:      checkout → Node 22 → npm ci (web) → lint → typecheck → test → build
              → npx playwright install --with-deps chromium → npx playwright test
              → upload web/out artifact (7 days)
```

Both lockfiles (`package-lock.json`, `web/package-lock.json`) are validated with `npm ci`
locally before release.

---

## 6. Manual / Visual QA (not automated)

Run `cd web && npm run build && npm run serve:out`, open `http://127.0.0.1:3100`:

- [ ] Desktop (≥1280) and narrow (~390px): sidebar ↔ drawer, no horizontal scroll
- [ ] PDF viewer loads originals (textbook, lecture PDF, JPG scan) and guide PDFs; toolbar
      search/zoom works; `/content/...` requests return 200
- [ ] Countdown ticks in Cairo time; exam states render correctly
- [ ] Keyboard-only pass: skip link, sidebar groups, dialog focus/Escape, MCQ/MSQ radios,
      essay textarea, palette navigation
- [ ] Reduced-motion preference disables dialog/shift animations
- [ ] Backup export downloads a JSON file; import restores; erase-all asks twice
- [ ] Refresh mid-simulation resumes with remaining time; expiry auto-submits

Known gaps: PDF canvas rendering is not asserted in automated tests (WASM/PDFium in headless
is environment-sensitive); timer expiry E2E would require a shortened clock; no screenshot
regression or automated axe audit yet.
