# Updating Subject Content — Playbook

How to change any subject's content after it is published, with the smallest
possible edit. This applies to `coa`, `os`, and every future subject. The site
is data-driven: each subject's content lives in `data/` (synced into `web/`),
and the UI, validators, and tests derive durations, counts, practice scope,
and mock blueprints from that data. **One instruction from the owner ("the
prof added X for subject Y") should be enough** — this playbook maps that
change across the subject.

## Where everything lives (per subject `<id>`)

| Concern | Canonical file(s) — edit these |
|---|---|
| Syllabus, chapters/sections, exam date, practice organization | `data/subjects/<id>.subject.json` (`organizationType`, `chapters[]` incl. `excludedSections` / `coverageExemptSections`, `syllabus.summary`, `examSchedule`) |
| Exam format: historical papers, mock template, generation profile | `data/exams/<id>/index.json` (`exams[]`, `mockTemplates[]`, `generation{}`) |
| Questions | `data/questions/<id>/parts/*.json` (never edit `bank.json` by hand) |
| Materials (originals) | `data/materials/<id>/index.json` + raw files under `subjects/<id>/` |
| Study guides | `data/study-guides/<id>/index.json` + PDFs |
| Exam companion PDFs | Generated from the exam index and canonical bank into `data/exam-companions/<id>/pdfs/` |

See [Exam Companion PDFs](exam-companion-pdfs.md) for the shared build,
validation, sync, provenance, and layout requirements.

`generation{}` in the exams index is the exam-format profile:
`blueprintSource` (always `professor-uploaded-finals`), `sourceExamIds`
(the uploaded finals the template mirrors), optional `deviationNote`
(differences the syllabus states), and `topicVocabulary`.

## Required rule: no orphan materials

Adding a raw file is not complete when the file is copied and appears as a
card in Original Materials. Every new or changed source must get a **subject-
wide impact sweep**: update every dependent representation and student-facing
path, and explicitly record why an area is unchanged or not applicable. Do
not mechanically duplicate a source or question across every chapter. Connect
it to the right subject scope, practice, exam, and guide surfaces instead.

| Source or change | Surfaces to review and update when applicable |
|---|---|
| Any new/changed raw file | `subjects/<id>/`, `data/manifests/inventory-<id>.json`, material category/metadata in `data/materials/<id>/index.json`, chapter/lecture/lab associations, and the viewer route produced by sync |
| Syllabus or scope | Subject chapters/sections, excluded and coverage-exempt sections, chapter/lecture practice organization, question and guide scope, exam format and schedule |
| Textbook, lecture, or lab | Material description and source location; relevant chapter/lecture map; distinct assessed concepts in `parts/*.json`; affected guide explanations, examples, and source references |
| Historical exam | Material entry, verbatim transcription and ambiguity notes, canonical historical question part with page references and worked answers, exam index and question IDs, exam-format/generation provenance, relevant chapter-practice tags and guide maps |
| Exam schedule | Material entry and `subject.examSchedule`, including the date/time shown in the workspace and its tests |
| Question or answer change | Canonical part file, assembled bank and coverage matrix, exam membership where relevant, practice eligibility, and any worked guide material that uses it |
| Study guide | Typst source, rebuilt PDF, guide index metadata and page count, chapter coverage notes, and links/references to the source material |
| Exam index, question/answer, bank version, or mock-selection change | Rebuild the exam companions and verify their generated manifest is current; see [Exam Companion PDFs](exam-companion-pdfs.md) |

Every row is an impact check, not a command to change unrelated data. When
review finds no dependency, record “reviewed — no change” and the reason in
the implementation/progress notes. An item that is relevant to assessed
coursework must be reachable through the applicable chapter/lecture practice
or exam flow, or have its deliberate exclusion documented.

Before calling the change complete, check each line:

- [ ] Raw source and inventory manifest are current.
- [ ] Material metadata and the student-facing viewer entry are correct.
- [ ] Subject scope and chapter/lecture/lab associations are correct.
- [ ] Relevant questions, answers, coverage, exam membership, and mock
      provenance are updated.
- [ ] Affected guide sources, PDFs, coverage notes, and index page counts agree.
- [ ] Affected exam companion PDFs and their generated manifest are current.
- [ ] Synced routes and the relevant automated tests cover the change.
- [ ] README/progress counts and change notes are current.
- [ ] Unaffected surfaces have an explicit “reviewed — no change” reason.

## Change matrix

### 0. Any new or changed source material

1. Inventory the raw file and identify what course concepts, scope, and
   student tasks it affects.
2. Follow the table above across the subject's configuration, materials,
   questions, exams, guides, and tests. Update the affected surfaces together;
   do not stop after adding a standalone material entry.
3. Keep the original file unchanged. Store transcriptions, worked answers,
   guide content, and metadata in their canonical `data/` locations.
4. Record areas reviewed but unaffected, then run the applicable validation
   and web checks in the command sequence below.

### A. Syllabus changed (scope, chapters, exam date)

1. Replace/add the professor's syllabus file under `subjects/<id>/`.
2. Update `data/subjects/<id>.subject.json`: chapter/section lists,
   `excludedSections`, `coverageExemptSections`,
   `syllabus: { source, summary }`, `examSchedule`, and `organizationType`
   if the basis changed (`chapter` ⇄ `lecture` — this alone switches the
   practice hub + sidebar label; no code change).
3. Remove/move questions in `parts/*.json` that fall outside the new scope
   (the validator rejects excluded-section questions and coverage gaps).
4. Reassemble + validate + sync (commands below). If the bank changed, bump
   `questionBankVersion` in the subject record **and** the exams index.

### B. Exam format changed (final duration, question count, topics, marks)

1. Update the uploaded paper(s) in `subjects/<id>/` and their
   transcriptions/materials entries if they are new papers (see D).
2. In `data/exams/<id>/index.json`: set the historical exams'
   `durationMinutes`, and make the single `final` mock template match —
   `durationMinutes` and `slots[]` (topics/labels) derived from those
   finals. Put any syllabus-stated deviation in `generation.deviationNote`.
   Keep `generation.sourceExamIds` pointing at the finals used.
3. If slot topics changed, ensure `parts/*.json` questions carry them
   (`generation.topicVocabulary` lists the subject's full vocabulary; the
   validator requires ≥1 eligible essay ≥5 marks per slot topic).
4. **No code changes.** UI copy derives durations/counts from the data, and
   the content validator fails if template duration ≠ source finals.

### C. Questions added/changed

1. Edit only `data/questions/<id>/parts/*.json` (ids per
   `question-generation.md` conventions).
2. `npx tsx scripts/question-processing/assemble.ts <id>` — merges parts
   into `bank.json` (version from the subject record) and validates with
   coverage. Never hand-edit `bank.json`.
3. Bump `questionBankVersion` in subject + exams index together when the
   bank content changes (generated papers record the version).

### D. New historical paper uploaded

1. Raw file → `subjects/<id>/…`; material entry → `data/materials/<id>/index.json`.
2. Transcribe questions into a `parts/historical-*.json` file (exam-style ids).
   Preserve printed numbering and wording; explain corrections or ambiguous
   choices in each affected question's `source.note`. Supply worked answers,
   but do not claim they are official unless an official key was supplied.
3. Add the `ExamDef` (questionIds, duration, dateLabel, materialId) to
   `data/exams/<id>/index.json`; if the scan duplicates an existing paper,
   set `duplicateOf` and reuse its question ids.
4. Tag every question for its chapter/lecture practice scope and map the new
   paper's topics into every affected guide. Add useful worked material, not
   duplicate copies of the exam questions.
5. Update `exam-structure.json` and `generation.sourceExamIds` if the paper
   changes or contributes to the real exam-format profile.
6. Assemble, regenerate coverage, rebuild affected guides and exam companions,
   validate, sync, and test the exam/material/practice routes. Companion PDFs
   cover every indexed historical exam and fixed seeded mock; use the shared
   [companion workflow](exam-companion-pdfs.md).

## Standard command sequence (after any change)

```bash
npm run inventory -- <id>                                # if raw files changed
npx tsx scripts/question-processing/assemble.ts <id>   # only if parts/ changed
npm run coverage                                         # regenerate coverage matrices
# For every changed guide source, compile and update its index pageCount:
npm run build:guides -- <guide-id>                      # from repository root
# Rebuild when exam metadata, questions/answers, bank version, or mock selection changes:
npm run build:exam-companions                           # from repository root
npm run validate:questions                             # all available subjects
npm run validate:content                               # cross-dataset + format profile
cd web
npm run sync && npm run lint && npm run typecheck && npm test && npm run build
npm run test:e2e                                        # from web/; builds then runs E2E
```

Check the generated materials, exam, guide, and chapter/lecture practice
routes after sync/build. Update question/material/exam/guide totals in
`README.md` and `docs/implementation/progress.md` when they change.

## What to tell me when requesting a change

Subject id + what the professor changed (new syllabus file, new final scan,
or a format note: duration / question count / topics / scope). Everything
above derives from `data/` — if a change seems to need a code edit, that is
a bug in the structure: fix it by moving the value into the subject's data
first, then the playbook stays one-file-deep.
