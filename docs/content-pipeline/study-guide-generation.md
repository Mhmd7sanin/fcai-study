# Visual Study Guide & PDF Generation Workflow

**Project:** Professor-Based Exam Preparation & Study Platform  
**Date:** 2026-12-27  
**Status:** Proposed

---

## 1. Purpose

Visual Study Guides are **professionally generated educational PDFs**, separate from the professor's original documents. Their purpose is to explain material in the clearest possible way — not merely summarize.

Two independent collections in the Study section:
- **Original Materials:** Professor's PDFs, textbook excerpts, labs (unchanged originals).
- **Visual Study Guides:** AI-assisted explanation PDFs generated chapter-by-chapter.

Never replace the original document with the generated document.

---

## 2. Generation Procedure (per chapter/lecture)

### Step 1 — Establish the exact range
Example: Computer Architecture — Chapter 1, Sections 1.1–1.15 (per syllabus.txt).
Extract all headings and subheadings within that range.

### Step 2 — Build a coverage map
List: main headings, subheadings, definitions, concepts, processes, examples, diagrams, important comparisons, equations.

### Step 3 — Explain each topic (best format per concept)
- Simple conceptual explanation
- Step-by-step explanation
- Comparison table
- Real-world analogy
- Worked example
- Visual diagram / flowchart / graph
- Mathematical derivation
- Worked numerical problem

Do not force one style onto every topic.

### Step 4 — Supplement difficult concepts
Brief prerequisite explanation only if needed. Mark supplementary info as outside course scope. Do not expand the syllabus.

### Step 5 — Generate original educational visuals (Officer)
Delegate to Officer for: CPU datapath, memory hierarchy, pipeline diagrams, instruction-cycle flowcharts, state-transition diagrams, process/thread illustrations, comparison tables, timelines.

Every diagram must:
- Represent the concept correctly
- Have clear labels
- Use consistent terminology
- Be readable at normal PDF zoom
- Have an appropriate caption
- Be referenced from the explanation

Prefer original SVG/vector diagrams. Generated images only when they improve understanding and are technically accurate. No decorative illustrations.

### Step 6 — Validate
Topic-to-explanation mapping. Flag: missing subheadings, weak explanations, unsupported claims, incorrect diagrams, missing source references.

### Step 7 — Generate the PDF (Typst)
Professionally typeset PDF including:
- Title page / polished opening
- Table of contents
- Hierarchical headings
- Consistent typography
- Clear section numbering
- Explanatory diagrams
- Tables
- Highlighted definitions
- Worked examples
- References
- Page numbers
- Appropriate spacing and margins

No excessive decorative colors or generic AI styling.

### Step 8 — Publish in the application
PDF appears in subject's Visual Study Guides section, viewed with the same EmbedPDF viewer as Original Materials.

---

## 3. PDF Generation Pipeline Selection

**Selected: Typst** (Option A)

| Criterion | Typst | HTML→PDF (Playwright) |
|---|---|---|
| Layout precision | Excellent (purpose-built typesetting) | Excellent (CSS) |
| SVG/image support | Native SVG | Excellent |
| Typography | High-quality, academic | Good (web fonts) |
| Arabic/Unicode | Good | Good |
| Reproducibility | High (single binary, deterministic) | High (pinned browser) |
| Maintainability | Typst markup (new skill to learn) | HTML/CSS (team already knows) |
| Build automation | CLI, simple | Heavier (Chromium bundle) |

**Decision:** Typst primary. Playwright/HTML kept as documented fallback only if Typst cannot meet a specific need. Do not introduce two engines without a real requirement.

**Pipeline:** `scripts/study-guide-generation/build-guide.ts` → Typst source → `scripts/pdf-generation/typst-pipeline.ts` → PDF → `web/public/content/<subject>/study-guides/`.

---

## 4. Agent Responsibilities

| Agent | Responsibility |
|---|---|
| Prob | Research difficult concepts, verify explanations, find reliable references, identify misconceptions. Textbook scope always controls. |
| Officer | Create original SVG/vector diagrams when visual explanation helps. Technically correct, labeled, captioned. |
| Arch-dev-planner | Verify every topic covered, explanations accurate, diagrams correct, scope not exceeded, document readable. |

---

## 5. Output Location

```
web/public/content/computer-architecture/study-guides/
├── ch1-introduction.pdf
├── ch2-mips-arithmetic.pdf
├── ch3-processor.pdf
├── ch4-pipeline.pdf
├── ch5-hazards.pdf
└── index.json   # study guide manifest (id, title, chapterId, url, generatedAt)
```

The `index.json` drives the Visual Study Guides section listing.

---

## 6. Quality Gates (per guide)

- [ ] Every syllabus section in range has an explanation
- [ ] Every diagram technically verified
- [ ] Source references present (filename, page, chapter)
- [ ] No content outside syllabus scope (supplementary marked)
- [ ] PDF paginates correctly, TOC matches headings
- [ ] Viewable in EmbedPDF viewer
