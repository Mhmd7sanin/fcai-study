# OS Final 2025 — Full OS Subject Integration Design

## Intent

Make `subjects/os/exams/final/OS Final 2025.pdf` a complete past-paper
experience and use it to strengthen chapter practice and all seven OS visual
study guides. Keep the original paper available on the site and expose its
questions wherever students study the relevant chapter.

## Goals

- Transcribe every objective and written/calculation item, with verified answer
  explanations and complete worked calculations.
- Register the historical exam, its questions, and the original PDF using the
  existing OS content model.
- Make the paper's questions available in all seven chapter practice scopes
  through their chapter/section tags; add supplementary authored questions only
  where the paper exposes a distinct practice gap.
- Update all seven Typst guide sources with chapter-relevant Final 2025
  references and worked/practice material, then rebuild the published PDFs.
- Update the exam-format/source metadata where it helps mocks and future
  maintenance, and validate the final integrated site content.

## Non-goals

- No new exam UI or question types; existing data-driven pages already support
  these questions, chapter filters, and exam records.
- No mass rewrite of the existing 326 OS questions. New exam items remain
  canonical in the historical part; chapter parts receive only useful,
  non-duplicate practice variants.
- No changes to other subjects or unrelated OS material.
- No commit or push.

## Constraints and source notes

- Source: the current seven-page PDF `OS Final 2025.pdf`; it has no accompanying
  answer key.
- The paper totals 60 marks and its date is identified only as 2025. The proposed
  exam duration is 120 minutes, matching the other OS finals.
- It labels both the TLB calculation and page-replacement problem Q3. Keep the
  printed reference in provenance while distinguishing the bank IDs/titles.
- Its Q5 prose requests four scheduling charts, while its results tables request
  six variants. Work out all six requested table columns and explain the
  discrepancy in the answer.
- Question coverage spans all seven OS chapters: ch1, ch2, ch3, ch5, ch6, ch8,
  and ch9. Chapter attribution is how existing chapter practice picks questions.
- Git shows the prior tracked `11- Final 2025.pdf` removed and this differently
  named, different-content PDF added. Preserve that current file state; do not
  restore or overwrite either source.

## Approaches considered

1. **Canonical exam + targeted chapter enrichment (selected):** keep exact paper
   questions once in a new historical-final part; tag every item for chapter
   practice; add only genuinely useful complementary variants to authored
   parts; update all seven guide sources with relevant worked examples and
   cross-references. Existing chapter and exam pages then share one bank.
2. **PDF listing only:** publish the source PDF without transcribing questions
   or updating guides. This would not make it useful in the question bank or
   chapter study flow, so it does not meet the request.
3. **Copy every exam item into each chapter part / rewrite all existing
   questions:** this duplicates canonical questions and creates needless
   divergence; chapter tagging and targeted variants are safer.

## Implementation calls

- Use exam id `final-2025`; add all question IDs to its `questionIds`.
- Store questions in a new OS historical-final part file, use source references
  to the current PDF, and include a worked explanation/model answer for every
  question.
- Ensure every exam item has the chapter/section/topic tags needed for it to be
  discoverable in chapter practice.
- Add only source-grounded practice variants that extend the paper's tested
  concepts or calculations and fill a real gap; do not paraphrase the exam or
  force an addition into a chapter that is already well covered.
- Add Final 2025 to exam-structure/generation provenance without changing mock
  slot counts unless validation or the real format requires a correction.
- Add per-chapter guide callouts/examples where they strengthen understanding;
  preserve each guide's current layout and textbook/lecture citations.
- Keep the PDF as the original exam material; do not create or claim an
  official answer-key PDF.
- Use existing OS question assembly, Typst generation, content sync, exam pages,
  and material pages; no UI changes are expected.

## Execution and verification

1. Independently solve and review the source exam, preserving its ambiguities.
2. Add the exam data, targeted chapter-practice additions, and metadata.
3. Enrich and compile the seven OS study guides, updating each guide's generated
   date/page count.
4. Assemble the OS bank and run both question and content validators.
5. Run web lint, typecheck, unit tests, production build, and Playwright E2E.
6. Review the resulting diff/status for generated files, unintended changes, or
   a missing PDF/site link. Do not commit or push.
