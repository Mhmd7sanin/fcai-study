import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import test from "node:test";
import { buildTypstDocument } from "../document";
import { loadResolvedExams, GENERATOR_VERSION } from "../exam-data";
import { sourceFingerprint } from "../build-exam-companions";
import { MarkdownToTypst } from "../markdown-to-typst";
import { renderDiagram, supportedVisualPresets } from "../diagrams";

const ROOT = process.cwd();

const OS_MOCK_001 = [
  "os-f25-q1-08", "os-f25-q1-12", "os-m22-q1-05", "os-f23-q1-21", "os-m19-q1-05",
  "os-f25-q1-06", "os-f23-q1-01", "os-ch5-013", "os-m19-q1-02", "os-m26-q1-04",
  "os-m26-q1-01", "os-ch3-007", "os-ch9-014", "os-f25-q1-19", "os-m19b-q2-4",
  "os-f25-q1-01", "os-m26-q1-03", "os-ch6-001", "os-m19-q1-09", "os-ch1-015",
  "os-m21-q1-01", "os-f23-q2-04", "os-f24-q1-28", "os-f24-q1-57", "os-f24-q1-46",
  "os-m22-q2-01", "os-f24-q1-54", "os-ch5-017", "os-f23-q3-04", "os-f24-q1-20",
  "os-m21-q1-06", "os-f25-q2-14", "os-ch2-015", "os-f23-q3-07", "os-ch6-016",
  "os-f24-q1-24", "os-f25-q2-08", "os-m21-q1-12", "os-f24-q1-45", "os-f24-q1-37",
  "os-ch1-005", "os-ch3-009", "os-ch5-005", "os-ch6-007", "os-ch8-011",
  "os-f25-page-replacement",
];
const COA_MOCK_001 = [
  "coa-ch1-011",
  "coa-f13-q5",
  "coa-f11-q3",
  "coa-f16-q1",
  "coa-f14-q1",
  "coa-f17-q1",
];

function fixtureQuestion(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    id: "fixture-question",
    type: "essay",
    marks: 1.25,
    questionText: "Prompt starts here.",
    explanation: "A concise explanation.",
    modelAnswer: "A concise model answer.",
    markingScheme: [{ criterion: "Correct method", marks: 1.25 }],
    commonMistakes: [],
    source: {
      type: "fixture",
      filename: "fixture.md",
      page: 1,
      examRef: "fixture-exam",
      examQuestion: "Q1",
      note: "A custom source note body.",
    },
    ...overrides,
  };
}

function fixtureDocument(questions: Record<string, unknown>[]) {
  return buildTypstDocument({
    subject: {
      id: "fixture",
      name: "Fixture Subject",
      shortName: "FIX",
    },
    exam: {
      id: "fixture-exam",
      title: "Fixture Exam",
      group: "historical",
      durationMinutes: 60,
    },
    bankVersion: 4,
    mockTemplate: null,
    questionIds: questions.map((question, index) => String(question.id ?? `q${index + 1}`)),
    questions,
  } as Parameters<typeof buildTypstDocument>[0]);
}

function wideTableMarkdown(totalColumns: number): string {
  const header = ["Row label", ...Array.from({ length: totalColumns - 1 }, (_, i) => `C${i + 1}`)];
  const rowA = ["Row A", ...Array.from({ length: totalColumns - 1 }, (_, i) => `A${i + 1}`)];
  const rowB = ["Row B", ...Array.from({ length: totalColumns - 1 }, (_, i) => `B${i + 1}`)];
  const row = (cells: string[]) => `| ${cells.join(" | ")} |`;
  return [
    row(header),
    row(header.map(() => "---")),
    row(rowA),
    row(rowB),
  ].join("\n");
}

test("resolves historical questions in canonical index order and mocks with the app selector", () => {
  const resolved = loadResolvedExams(ROOT);
  assert.equal(resolved.length, 27);

  for (const subjectId of ["os", "coa"]) {
    const index = JSON.parse(
      fs.readFileSync(path.join(ROOT, "data", "exams", subjectId, "index.json"), "utf8")
    ) as { exams: Array<{ id: string; group: string; questionIds: string[] }> };
    for (const exam of index.exams.filter((item) => item.group !== "mock")) {
      const paper = resolved.find((item) => item.subject.id === subjectId && item.exam.id === exam.id);
      assert.ok(paper, `expected resolved paper ${subjectId}/${exam.id}`);
      assert.deepEqual(paper.questionIds, exam.questionIds);
    }
  }

  assert.deepEqual(
    resolved.find((item) => item.subject.id === "os" && item.exam.id === "mock-001")?.questionIds,
    OS_MOCK_001
  );
  assert.deepEqual(
    resolved.find((item) => item.subject.id === "coa" && item.exam.id === "mock-001")?.questionIds,
    COA_MOCK_001
  );
});

test("supports every named visual preset reached by current OS/COA papers", () => {
  assert.deepEqual(supportedVisualPresets(), [
    "coa-amdahl",
    "coa-cpu-time",
    "os-dual-mode",
    "os-ipc",
    "os-page-fault",
    "os-paging",
    "os-process-states",
    "os-segmentation",
    "os-storage-hierarchy",
    "os-thrashing",
  ]);
  for (const preset of supportedVisualPresets()) {
    const diagram = renderDiagram("visual", preset);
    assert.ok(diagram?.svg.includes("<svg"), `expected SVG for ${preset}`);
  }
});

test("renders structured diagrams and rejects malformed or unsupported fences", () => {
  const gantt = renderDiagram("gantt", "title: FCFS\nP1:0-3\nP2:3-8");
  const bits = renderDiagram("bits", "title: address\nTag:8 | Index:4 | Offset:4");
  const memmap = renderDiagram("memmap", "title: Memory\nOS:2:navy\nP1:5:rust");
  assert.equal(gantt?.title, "FCFS");
  assert.match(bits?.svg ?? "", /Index/);
  assert.match(memmap?.svg ?? "", /P1/);
  assert.throws(() => renderDiagram("visual", "os-not-a-real-diagram"), /Unsupported visual preset/);
  assert.throws(() => renderDiagram("gantt", "P1:0-0"), /end must be greater/);
  assert.throws(() => renderDiagram("bits", "bad spec"), /Unsupported bits field/);
  assert.throws(() => renderDiagram("memmap", "P1:4:ultraviolet"), /Unsupported memmap tone/);
});

test("converts GFM, links, code, math and Typst-sensitive text without executing raw HTML", () => {
  const converter = new MarkdownToTypst();
  const output = converter.render([
    "## Details",
    "",
    "Keep **bold**, *emphasis*, ~~removed~~, [the source](https://example.org/a?x=1&y=2), and `a#b`.",
    "",
    "| Field | Value |",
    "|:--|--:|",
    "| mode | user |",
    "",
    "- [x] checked",
    "- [ ] pending",
    "",
    "Inline math: $x^2 + y^2$.",
    "",
    "```c",
    "puts(\"quote \\\" and # stays literal\");",
    "```",
    "",
    "<script>alert('not executed')</script>",
  ].join("\n"));

  assert.match(output, /#heading\(level: 2\)/);
  assert.match(output, /#strong\[/);
  assert.match(output, /#emph\[/);
  assert.match(output, /#strike\[/);
  assert.match(output, /#link\("https:\/\/example\.org\/a\?x=1&y=2"\)/);
  assert.match(output, /#table\(columns: 2/);
  assert.match(output, /\[x\]/);
  assert.match(output, /\[ \]/);
  assert.match(output, /\$x\^2 \+ y\^2\$/);
  assert.match(output, /#raw\(/);
  assert.match(output, /&lt;script&gt;|#text\("<script>/);
  assert.doesNotMatch(output, /#html\(/);
});

test("preserves thousands separators inside math", () => {
  const converter = new MarkdownToTypst();
  const output = converter.render(
    "Memory is $65,536$ bytes, and half is $\\frac{65,536}{2}$ bytes."
  );
  assert.equal((output.match(/upright\("65,536"\)/g) ?? []).length, 2);
  assert.match(output, /frac\(\s*upright\("65,536"\)\s*,\s*2\s*\)/);

  const texGroupedOutput = converter.render(
    "Total: $\\text{Total} = 65{,}536 \\times 173 = 11{,}337{,}728 \\text{ bits}$."
  );
  assert.match(texGroupedOutput, /upright\("65,536"\)/);
  assert.match(texGroupedOutput, /upright\("11,337,728"\)/);
  assert.doesNotMatch(texGroupedOutput, /\d+\(\s*,\s*\)\d+/);
});

test("splits 20-plus-column Markdown tables into labeled groups with repeated row labels and headers", () => {
  const converter = new MarkdownToTypst();
  const pageReplacement = converter.render(wideTableMarkdown(21));
  assert.equal((pageReplacement.match(/#table\(columns:/g) ?? []).length, 4);
  assert.match(pageReplacement, /Column group 1 of 4 · data columns 1–5 of 20/);
  assert.match(pageReplacement, /Column group 4 of 4 · data columns 16–20 of 20/);
  for (let column = 1; column <= 20; column++) {
    assert.ok(pageReplacement.includes(`#text("C${column}")`), `missing page-reference header C${column}`);
    assert.ok(pageReplacement.includes(`#text("A${column}")`), `missing first-row cell A${column}`);
    assert.ok(pageReplacement.includes(`#text("B${column}")`), `missing second-row cell B${column}`);
  }
  assert.ok((pageReplacement.match(/#text\("Row label"\)/g) ?? []).length >= 4);
  assert.ok((pageReplacement.match(/#text\("Row A"\)/g) ?? []).length >= 4);

  const pipeline = converter.render(wideTableMarkdown(29));
  assert.equal((pipeline.match(/#table\(columns:/g) ?? []).length, 6);
  assert.match(pipeline, /Column group 6 of 6 · data columns 26–28 of 28/);
  assert.match(pipeline, /#table\(columns: 4,/);
  for (let column = 1; column <= 28; column++) {
    assert.ok(pipeline.includes(`#text("C${column}")`), `missing cycle header C${column}`);
    assert.ok(pipeline.includes(`#text("A${column}")`), `missing cycle cell A${column}`);
    assert.ok(pipeline.includes(`#text("B${column}")`), `missing cycle cell B${column}`);
  }
});

test("covers the canonical OS final-2025 page-replacement and COA 28-cycle tables", () => {
  const bankQuestion = (subjectId: "os" | "coa", questionId: string) => {
    const bank = JSON.parse(
      fs.readFileSync(path.join(ROOT, "data", "questions", subjectId, "bank.json"), "utf8")
    ) as { questions: Array<{ id: string; modelAnswer?: string }> };
    const question = bank.questions.find((candidate) => candidate.id === questionId);
    assert.ok(question?.modelAnswer, `expected model answer for ${questionId}`);
    return question.modelAnswer;
  };

  const osOutput = new MarkdownToTypst().render(
    bankQuestion("os", "os-f25-page-replacement")
  );
  assert.equal((osOutput.match(/Column group 1 of 4/g) ?? []).length, 2);
  assert.equal((osOutput.match(/Column group 4 of 4/g) ?? []).length, 2);
  assert.match(osOutput, /data columns 16–20 of 20/);

  const coaOutput = new MarkdownToTypst().render(bankQuestion("coa", "coa-f11-q6"));
  assert.match(coaOutput, /Column group 1 of 6 · data columns 1–5 of 28/);
  assert.match(coaOutput, /Column group 6 of 6 · data columns 26–28 of 28/);
  for (let cycle = 1; cycle <= 28; cycle++) {
    assert.ok(coaOutput.includes(`#text("${cycle}")`), `missing COA cycle ${cycle}`);
  }
});

test("keeps precise marks and totals to hundredths", () => {
  const built = fixtureDocument([
    fixtureQuestion({
      id: "fractional-a",
      marks: 1.25,
      markingScheme: [{ criterion: "First criterion", marks: 1.25 }],
    }),
    fixtureQuestion({
      id: "fractional-b",
      marks: 1.05,
      markingScheme: [{ criterion: "Second criterion", marks: 1.05 }],
      source: { type: "fixture", examQuestion: "Q2" },
    }),
  ]);
  assert.match(built.source, /Question 01 of 2 · Q1 · 1\.25 marks/);
  assert.match(built.source, /Question 02 of 2 · Q2 · 1\.05 marks/);
  assert.match(built.source, /\(1\.25 marks\)/);
  assert.match(built.source, /\(1\.05 marks\)/);
  assert.match(built.source, /Total marks: 2\.3/);
});

test("keeps question headings with prompt content and source metadata with the start of its custom note", () => {
  const built = fixtureDocument([fixtureQuestion()]);
  const headingIndex = built.source.indexOf("#heading(level: 2)[#text(\"Question 01 of 1");
  const promptIndex = built.source.indexOf('#text("Prompt starts here.")');
  assert.ok(headingIndex >= 0 && promptIndex > headingIndex);
  const promptClusterStart = built.source.lastIndexOf("#block(breakable: false)[", headingIndex);
  const promptClusterEnd = built.source.indexOf("\n]\n", promptIndex);
  assert.ok(promptClusterStart >= 0 && promptClusterEnd > promptIndex);
  assert.ok(built.source.slice(promptClusterStart, promptClusterEnd).includes("Prompt starts here."));

  const noteIndex = built.source.indexOf('#text("A custom source note body.")');
  const noteClusterStart = built.source.lastIndexOf("#block(breakable: false)[", noteIndex);
  const noteClusterEnd = built.source.indexOf("\n]\n", noteIndex);
  assert.ok(noteClusterStart >= 0 && noteClusterEnd > noteIndex);
  const noteCluster = built.source.slice(noteClusterStart, noteClusterEnd);
  assert.match(noteCluster, /Source note/);
  assert.match(noteCluster, /Type: fixture/);
  assert.match(noteCluster, /#line\(length: 100%/);
  assert.match(noteCluster, /A custom source note body\./);
  assert.match(built.source, /#block\(above: 22pt, below: 22pt\)/);
  assert.match(built.source, /#v\(17pt\)/);
});

test("separates list blocks from following paragraphs to avoid model-answer overlap", () => {
  const output = fixtureDocument([
    fixtureQuestion({
      modelAnswer:
        "At time 3, the queue is set.\n\n- Average waiting time: 8.5 units.\n- Average turnaround: 13.75 units.\n\nThe next explanation paragraph.",
    }),
  ]).source;
  assert.match(output, /#block\(above: 0\.25em, below: 0\.6em\)\[#list\(/);
  const listEnd = output.indexOf("]\n#block(above: 0pt, below: 0.55em)[");
  assert.ok(listEnd > 0, "expected a distinct paragraph block after the list block");
  assert.ok(output.indexOf("The next explanation paragraph.") > listEnd);
});

test("builds spaced prompt, answer and explanation sections and emits stable source fingerprints", () => {
  const resolved = loadResolvedExams(ROOT).find(
    (item) => item.subject.id === "os" && item.exam.id === "midterm-2019"
  );
  assert.ok(resolved);
  const built = buildTypstDocument(resolved);
  assert.match(built.source, /#v\(17pt\)/);
  assert.match(built.source, /#block\(above: 22pt, below: 22pt\)/);
  assert.match(built.source, /Prompt/);
  assert.match(built.source, /Answer/);
  assert.match(built.source, /Explanation/);
  assert.match(built.source, /Paper source note/);
  const expectedHash = createHash("sha256")
    .update(
      JSON.stringify({
        subjectId: resolved.subject.id,
        bankVersion: resolved.bankVersion,
        exam: resolved.sourceExam,
        template: resolved.sourceTemplate,
        questionIds: resolved.questionIds,
        questions: resolved.questions,
        generatorVersion: GENERATOR_VERSION,
      }),
      "utf8"
    )
    .digest("hex");
  assert.equal(sourceFingerprint(resolved), expectedHash);
});
