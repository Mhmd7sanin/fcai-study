# Updating Subject Content — Playbook

How to change a subject's syllabus, exam format, or questions after it is
published, with the smallest possible edit. The site is data-driven: each
subject's content lives in `data/` (synced into `web/`), and the UI,
validators, and tests derive durations, counts, practice scope, and mock
blueprints from that data. **One instruction from the owner ("the prof
changed X for subject Y") should be enough** — this playbook says which
files that maps to.

## Where everything lives (per subject `<id>`)

| Concern | Canonical file(s) — edit these |
|---|---|
| Syllabus, chapters/sections, exam date, practice organization | `data/subjects/<id>.subject.json` (`organizationType`, `chapters[]` incl. `excludedSections` / `coverageExemptSections`, `syllabus.summary`, `examSchedule`) |
| Exam format: historical papers, mock template, generation profile | `data/exams/<id>/index.json` (`exams[]`, `mockTemplates[]`, `generation{}`) |
| Questions | `data/questions/<id>/parts/*.json` (never edit `bank.json` by hand) |
| Materials (originals) | `data/materials/<id>/index.json` + raw files under `subjects/<id>/` |
| Study guides | `data/study-guides/<id>/index.json` + PDFs |

`generation{}` in the exams index is the exam-format profile:
`blueprintSource` (always `professor-uploaded-finals`), `sourceExamIds`
(the uploaded finals the template mirrors), optional `deviationNote`
(differences the syllabus states), and `topicVocabulary`.

## Change matrix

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
3. Add the `ExamDef` (questionIds, duration, dateLabel, materialId) to
   `data/exams/<id>/index.json`; if the scan duplicates an existing paper,
   set `duplicateOf` and reuse its question ids.
4. If it becomes a blueprint source, add its id to `generation.sourceExamIds`.
5. Assemble + validate + sync.

## Standard command sequence (after any change)

```bash
npx tsx scripts/question-processing/assemble.ts <id>   # only if parts/ changed
npm run validate:questions                             # all available subjects
npm run validate:content                               # cross-dataset + format profile
cd web && npm run sync && npm run lint && npm run typecheck && npm test && npm run build
```

## What to tell me when requesting a change

Subject id + what the professor changed (new syllabus file, new final scan,
or a format note: duration / question count / topics / scope). Everything
above derives from `data/` — if a change seems to need a code edit, that is
a bug in the structure: fix it by moving the value into the subject's data
first, then the playbook stays one-file-deep.
