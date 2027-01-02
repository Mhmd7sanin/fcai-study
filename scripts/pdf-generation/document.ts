import type { QuestionInput } from "../shared/schema";
import { typstString, MarkdownToTypst } from "./markdown-to-typst";
import type { ExamRecord, ResolvedExam } from "./exam-data";

export interface BuiltDocument {
  source: string;
  assets: ReturnType<MarkdownToTypst["getAssets"]>;
}

function text(value: string): string {
  return `#text(${typstString(value)})`;
}

function formatMarksFromHundredths(hundredths: number): string {
  const cents = Math.round(hundredths);
  const sign = cents < 0 ? "-" : "";
  const absolute = Math.abs(cents);
  const whole = Math.floor(absolute / 100);
  const fraction = absolute % 100;
  if (fraction === 0) return `${sign}${whole}`;
  const fractionText = String(fraction).padStart(2, "0").replace(/0$/, "");
  return `${sign}${whole}.${fractionText}`;
}

function formatMarks(marks: number): string {
  return formatMarksFromHundredths(Math.round(marks * 100));
}

function markLabel(marks: number): string {
  return `${formatMarks(marks)} mark${marks === 1 ? "" : "s"}`;
}

function sectionCard(
  label: string,
  content: string[],
  tone: "prompt" | "answer" | "explanation" | "source",
  options: {
    heading?: string;
    keepContentParts?: number;
    separatorBeforeContentIndex?: number;
  } = {}
): string {
  const colors = {
    prompt: { fill: "#f3f6f8", stroke: "#284b70", label: "#284b70" },
    answer: { fill: "#f6f2e6", stroke: "#a77d1e", label: "#76580e" },
    explanation: { fill: "#eef3ee", stroke: "#52755a", label: "#42634a" },
    source: { fill: "#f8f9fa", stroke: "#9ba8b4", label: "#586675" },
  }[tone];
  const keepCount = Math.max(1, Math.min(content.length || 1, options.keepContentParts ?? 1));
  const keptContent = content.slice(0, keepCount);
  const remaining = content.slice(keepCount).join("\n");
  const kept = keptContent
    .map((part, index) => {
      const separator =
        options.separatorBeforeContentIndex === index
          ? `#v(6pt)\n#line(length: 100%, stroke: 0.45pt + rgb("#d5dce3"))\n#v(6pt)\n`
          : "";
      return `${separator}${part}`;
    })
    .join("\n");
  return `#block(breakable: true, width: 100%, fill: rgb("${colors.fill}"), stroke: (left: 2pt + rgb("${colors.stroke}")), radius: 3pt, inset: (left: 10pt, right: 10pt, top: 9pt, bottom: 9pt))[
#block(breakable: false)[
${options.heading ?? ""}
#text(size: 8.5pt, weight: "bold", fill: rgb("${colors.label}"))[${text(label)}]
#v(6pt)
${kept}
]
${remaining}
]`;
}

function renderContext(question: QuestionInput): string {
  if (!question.context) return "";
  const language = question.context.codeLanguage;
  const languageLabel = language
    ? `#text(size: 7.5pt, weight: "bold", fill: rgb("#586675"))[${text(language)}]#v(3pt)`
    : "";
  return `#block(above: 0.55em, below: 0.8em, fill: rgb("#f3f6f8"), stroke: 0.4pt + rgb("#d5dce3"), radius: 3pt, inset: 7pt)[${languageLabel}#raw(${typstString(question.context.code)}, block: true)]`;
}

function optionLine(marker: string, content: string): string {
  return `#block(above: 2pt, below: 2pt)[#grid(columns: (24pt, 1fr), gutter: 4pt, [#strong[${text(marker)}]], [${content}])]`;
}

function renderOptions(
  question: Extract<QuestionInput, { type: "mcq" | "msq" | "true_false" }>,
  markdown: MarkdownToTypst
): string[] {
  const options = question.options.map((option, index) => {
    const letter = String.fromCharCode(65 + index);
    return optionLine(`${letter}.`, markdown.renderInlineFragment(option.text));
  });
  return [`#v(8pt)
#text(size: 8.5pt, weight: "bold", fill: rgb("#586675"))[${text("Options")}]
#v(4pt)`, ...options];
}

function renderAnswer(question: QuestionInput, markdown: MarkdownToTypst): string[] {
  if (question.type === "essay") {
    const modelParts = markdown.renderParts(question.modelAnswer);
    const criteria = question.markingScheme.map((step) =>
      optionLine("•", `#text(${typstString(step.criterion)}) #text(size: 8pt, fill: rgb("#586675"))[(${markLabel(step.marks)})]`)
    );
    const mistakes = question.commonMistakes.map((mistake) =>
      optionLine("•", markdown.renderInlineFragment(mistake))
    );
    return [
      `#text(size: 8.5pt, weight: "bold", fill: rgb("#76580e"))[${text("Model answer")}]`,
      `#v(4pt)`,
      modelParts.shift() ?? "",
      ...modelParts,
      `#v(12pt)`,
      `#text(size: 8.5pt, weight: "bold", fill: rgb("#76580e"))[${text("Marking scheme")}]`,
      `#v(4pt)`,
      ...criteria,
      `#v(10pt)`,
      `#text(size: 8.5pt, weight: "bold", fill: rgb("#76580e"))[${text("Common mistakes")}]`,
      `#v(4pt)`,
      ...mistakes,
    ];
  }

  const byId = new Map(question.options.map((option, index) => [option.id, { option, index }]));
  const correct = question.correctOptionIds.map((id) => {
    const match = byId.get(id);
    if (!match) throw new Error(`Question ${question.id} has a correctOptionId "${id}" with no option.`);
    const letter = String.fromCharCode(65 + match.index);
    return optionLine(letter, markdown.renderInlineFragment(match.option.text));
  });
  if (!correct.length) throw new Error(`Objective question ${question.id} has no correct option.`);
  return [`#text(size: 8.5pt, weight: "bold", fill: rgb("#76580e"))[${text(question.type === "msq" ? "Correct selections" : "Correct answer")}]
#v(4pt)
${correct.join("\n")}`];
}

function renderOptionExplanations(question: QuestionInput, markdown: MarkdownToTypst): string[] {
  if (question.type !== "mcq" && question.type !== "msq") return [];
  const explanations = question.optionExplanations;
  if (!explanations || Object.keys(explanations).length === 0) return [];
  const byId = new Map(question.options.map((option, index) => [option.id, { option, index }]));
  const entries = Object.entries(explanations);
  const unknown = entries.find(([id]) => !byId.has(id));
  if (unknown) {
    throw new Error(`Question ${question.id} has an explanation for missing option "${unknown[0]}".`);
  }
  return [`#v(10pt)
#text(size: 8.5pt, weight: "bold", fill: rgb("#42634a"))[${text("Option explanations")}]
#v(4pt)`,
    ...entries
    .sort(([a], [b]) => byId.get(a)!.index - byId.get(b)!.index)
    .map(([id, explanation]) => {
      const option = byId.get(id)!;
      const letter = String.fromCharCode(65 + option.index);
      return optionLine(`${letter}.`, markdown.renderInlineFragment(explanation));
    })];
}

function renderQuestion(
  question: QuestionInput,
  index: number,
  total: number,
  markdown: MarkdownToTypst
): string {
  const sourceQuestion = question.source.examQuestion
    ? ` · ${question.source.examQuestion}`
    : "";
  const heading = `Question ${String(index + 1).padStart(2, "0")} of ${total}${sourceQuestion} · ${markLabel(question.marks)}`;
  const promptParts = markdown.renderParts(question.questionText);
  if (question.context) promptParts.push(renderContext(question));
  if (question.type !== "essay") {
    promptParts.push(...renderOptions(question, markdown));
  }
  const prompt = sectionCard("Prompt", promptParts.filter(Boolean), "prompt", {
    heading: `#heading(level: 2)[${text(heading)}]\n#v(8pt)`,
    keepContentParts: 1,
  });
  const answer = sectionCard("Answer", renderAnswer(question, markdown), "answer");
  const explanationParts = markdown.renderParts(question.explanation);
  explanationParts.push(...renderOptionExplanations(question, markdown));
  const explanation = sectionCard(
    "Explanation",
    explanationParts,
    "explanation"
  );
  const provenanceParts = [
    `Type: ${question.source.type}`,
    question.source.filename ? `File: ${question.source.filename}` : "",
    question.source.page ? `Page: ${question.source.page}` : "",
    question.source.examRef ? `Exam: ${question.source.examRef}` : "",
    question.source.examQuestion ? `Question: ${question.source.examQuestion}` : "",
    question.source.lectureRef ? `Lecture: ${question.source.lectureRef}` : "",
    question.source.section ? `Section: ${question.source.section}` : "",
  ].filter(Boolean);
  const sourceParts = [
    provenanceParts.length ? `#text(size: 8pt, fill: rgb("#586675"))[${text(provenanceParts.join(" · "))}]` : "",
  ];
  if (question.source.note) sourceParts.push(...markdown.renderParts(question.source.note));
  const sourceContent = sourceParts.filter(Boolean);
  const source = sourceContent.length
    ? sectionCard("Source note", sourceContent, "source", {
        keepContentParts: question.source.note ? Math.min(2, sourceContent.length) : 1,
        separatorBeforeContentIndex: question.source.note ? 1 : undefined,
      })
    : "";

  return `#block(above: 22pt, below: 22pt)[
${prompt}
#v(17pt)
${answer}
#v(17pt)
${explanation}
${source ? `#v(13pt)\n${source}` : ""}
]`;
}

function renderExamMetadata(
  exam: ExamRecord,
  bankVersion: number,
  questionCount: number,
  totalMarksHundredths: number
): string {
  const rows = [
    exam.dateLabel ? `Date: ${exam.dateLabel}` : "",
    `Duration: ${exam.durationMinutes} minutes`,
    `Questions: ${questionCount}`,
    `Total marks: ${formatMarksFromHundredths(totalMarksHundredths)}`,
    exam.group === "mock" ? `Seed: ${exam.seed}` : "",
    exam.group === "mock" ? `Question bank version: ${bankVersion}` : "",
  ].filter(Boolean);
  return rows
    .map(
      (row) =>
        `#block(above: 2pt, below: 2pt)[#text(size: 10pt, fill: rgb("#25313b"))[${text(row)}]]`
    )
    .join("\n");
}

export function buildTypstDocument(resolved: ResolvedExam): BuiltDocument {
  const markdown = new MarkdownToTypst();
  const { subject, exam, bankVersion, questions } = resolved;
  const totalMarksHundredths = questions.reduce(
    (sum, question) => sum + Math.round(question.marks * 100),
    0
  );
  const instructions = exam.instructions
    ? `#v(20pt)
#block(fill: rgb("#f3f6f8"), stroke: (left: 2pt + rgb("#284b70")), inset: 10pt, radius: 3pt)[
#text(size: 8.5pt, weight: "bold", fill: rgb("#284b70"))[${text("Instructions")}]
#v(6pt)
${markdown.render(exam.instructions)}
]`
    : "";
  const examSourceNote = exam.sourceNote
    ? `#v(14pt)
#text(size: 8.5pt, weight: "bold", fill: rgb("#586675"))[${text("Paper source note")}]
#v(4pt)
${markdown.render(exam.sourceNote)}`
    : "";
  const duplicateNote = exam.duplicateOf
    ? `#v(10pt)
#text(size: 8.5pt, fill: rgb("#586675"))[${text(`Duplicate of indexed paper ${exam.duplicateOf}.`)}]`
    : "";
  const questionsSource = questions
    .map((question, index) => renderQuestion(question, index, questions.length, markdown))
    .join("\n");
  const source = `#set document(title: ${typstString(`${subject.shortName} — ${exam.title}`)}, author: "FCAI Study")
#set page(
  paper: "a4",
  margin: (top: 18mm, bottom: 19mm, left: 19mm, right: 19mm),
  footer: context [
    #line(length: 100%, stroke: 0.4pt + rgb("#c7d0d9"))
    #v(4pt)
    #align(right)[#text(size: 8pt, fill: rgb("#586675"))[Page #counter(page).display()]]
  ],
)
#set text(size: 10.5pt, fill: rgb("#25313b"))
#set par(leading: 0.72em, spacing: 0.72em)
#set heading(numbering: none)
#show heading.where(level: 1): set text(size: 25pt, weight: "bold", fill: rgb("#284b70"))
#show heading.where(level: 2): set text(size: 13.5pt, weight: "bold", fill: rgb("#284b70"))
#show heading.where(level: 3): set text(size: 11pt, weight: "bold", fill: rgb("#52755a"))

#align(center)[
  #v(38pt)
  #text(size: 9pt, weight: "bold", fill: rgb("#52755a"))[${text(`${subject.shortName} · QUESTIONS & ANSWERS`)}]
  #v(16pt)
  #heading(level: 1)[${text(exam.title)}]
  #v(9pt)
  #text(size: 12pt, fill: rgb("#586675"))[${text(subject.name)}]
]
#v(18pt)
#block(fill: rgb("#f8f9fa"), stroke: 0.6pt + rgb("#d5dce3"), radius: 4pt, inset: 12pt)[
${renderExamMetadata(exam, bankVersion, questions.length, totalMarksHundredths)}
]
${instructions}
${examSourceNote}
${duplicateNote}
#v(26pt)
#outline(title: "Contents", depth: 2)
#pagebreak()

${questionsSource}
`;

  return { source, assets: markdown.getAssets() };
}
