import { unified } from "unified";
import remarkGfm from "remark-gfm";
import remarkMath from "remark-math";
import remarkParse from "remark-parse";
import { renderDiagram, type DiagramAsset } from "./diagrams";

interface MarkdownNode {
  type: string;
  value?: string;
  children?: MarkdownNode[];
  position?: { start?: { line?: number } };
  [key: string]: unknown;
}

const markdownProcessor = unified().use(remarkParse).use(remarkGfm).use(remarkMath);

export function typstString(value: string): string {
  let result = '"';
  for (const character of value) {
    const codePoint = character.codePointAt(0) ?? 0;
    if (character === "\\") result += "\\\\";
    else if (character === '"') result += '\\"';
    else if (character === "\n") result += "\\n";
    else if (character === "\r") result += "\\r";
    else if (character === "\t") result += "\\t";
    else if (codePoint < 0x20 || codePoint === 0x7f) {
      result += `\\u{${codePoint.toString(16)}}`;
    } else {
      result += character;
    }
  }
  return `${result}"`;
}

function textExpr(value: string): string {
  return `#text(${typstString(value)})`;
}

function escapeMath(value: string): string {
  // Typst math is deliberately separate from markup text. Unsupported TeX
  // syntax is left for Typst to reject, rather than silently rewritten.
  return value.replace(/\r\n?/g, "\n");
}

function isUnambiguousMath(value: string): boolean {
  const source = value.trim();
  if (!source) return false;
  // Canonical MIPS text uses `$t0`, `$s1`, `$a0`, `$zero`, and numeric
  // registers as notation. When remark-math pairs those delimiters across
  // prose, preserve the exact source visibly instead of treating it as math.
  if (/\b(?:zero|at|v[0-1]|a[0-3]|t[0-9]|s[0-7]|k[0-1]|gp|sp|fp|ra)\b/i.test(source)) {
    return false;
  }
  return /[\\^_=+×÷*/<>≤≥∑∫{}]/.test(source) ||
    /\b\d{1,3}(?:,\d{3})+\b/.test(source);
}

function readTexGroup(source: string, start: number): { value: string; end: number } {
  if (source[start] !== "{") throw new Error("Expected a braced group in TeX math.");
  let depth = 1;
  let value = "";
  for (let index = start + 1; index < source.length; index++) {
    const character = source[index];
    if (character === "\\" && index + 1 < source.length) {
      value += character + source[index + 1];
      index++;
      continue;
    }
    if (character === "{") {
      depth++;
      value += character;
    } else if (character === "}") {
      depth--;
      if (depth === 0) return { value, end: index + 1 };
      value += character;
    } else {
      value += character;
    }
  }
  throw new Error("Unclosed braced group in TeX math.");
}

function texToTypstMath(source: string): string {
  const replacements: Record<string, string> = {
    approx: "≈",
    cdot: "dot",
    cdots: "dots.c",
    infty: "infinity",
    lim: "lim",
    ll: "≪",
    max: "max",
    big: "",
    Big: "",
    bigg: "",
    Bigg: "",
    qquad: " ",
    quad: " ",
    right: "",
    left: "",
    text: "",
    mathrm: "",
    times: "times",
    to: "→",
    Rightarrow: "⇒",
    Longleftrightarrow: "⇔",
    le: "≤",
    leq: "≤",
    ge: "≥",
    geq: "≥",
  };
  const mathWords = new Set([
    "infinity",
    "lim",
    "max",
    "min",
    "times",
    "dot",
    "dots",
    "log",
    "ln",
    "sin",
    "cos",
    "tan",
    "arcsin",
    "arccos",
    "arctan",
    "sup",
    "inf",
    "det",
    "gcd",
  ]);

  let result = "";
  for (let index = 0; index < source.length; ) {
    const character = source[index];
    const groupedNumber =
      /^(?:\d{1,3})(?:(?:,|\{,\})\d{3})+(?:\.\d+)?(?![\d,])/.exec(source.slice(index))?.[0];
    if (groupedNumber) {
      // A comma inside Typst function-style math (notably frac(...)) separates
      // arguments. TeX also writes a numeric grouping comma as `{,}`, which
      // would otherwise become a parenthesized math punctuation mark. Render
      // both forms as literal upright text so grouping survives unchanged.
      const normalizedNumber = groupedNumber.replace(/\{,\}/g, ",");
      result += `upright(${typstString(normalizedNumber)})`;
      index += groupedNumber.length;
      continue;
    }
    if (character === "\\") {
      const next = source[index + 1];
      if (next === "," || next === ":") {
        result += " ";
        index += 2;
        continue;
      }
      if (next === ";") {
        result += " ";
        index += 2;
        continue;
      }
      if (next === "!") {
        result += " ";
        index += 2;
        continue;
      }
      if (next === "%") {
        result += "%";
        index += 2;
        continue;
      }
      const commandMatch = /^[A-Za-z]+/.exec(source.slice(index + 1));
      if (!commandMatch) {
        throw new Error(`Unsupported TeX math escape "${source.slice(index, index + 2)}".`);
      }
      const command = commandMatch[0];
      const afterCommand = index + command.length + 1;
      if (command === "frac") {
        let cursor = afterCommand;
        while (/\s/.test(source[cursor] ?? "")) cursor++;
        const numerator = readTexGroup(source, cursor);
        cursor = numerator.end;
        while (/\s/.test(source[cursor] ?? "")) cursor++;
        const denominator = readTexGroup(source, cursor);
        result += ` frac(${texToTypstMath(numerator.value)}, ${texToTypstMath(denominator.value)}) `;
        index = denominator.end;
        continue;
      }
      if (command === "text" || command === "mathrm") {
        let cursor = afterCommand;
        while (/\s/.test(source[cursor] ?? "")) cursor++;
        const group = readTexGroup(source, cursor);
        result += ` upright(${typstString(group.value)}) `;
        index = group.end;
        continue;
      }
      const replacement = replacements[command];
      if (replacement === undefined) {
        throw new Error(`Unsupported TeX math command "\\${command}".`);
      }
      result += ` ${replacement} `;
      index = afterCommand;
      continue;
    }
    if (/[A-Za-z]/.test(character)) {
      const word = /^[A-Za-z]+/.exec(source.slice(index))?.[0] ?? character;
      result += word.length > 1 && !mathWords.has(word)
        ? `upright(${typstString(word)})`
        : word;
      index += word.length;
      continue;
    }
    if (character === "{") result += "(";
    else if (character === "}") result += ")";
    else result += character;
    index++;
  }
  return result;
}

function nodeLine(node: MarkdownNode): string {
  const line = node.position?.start?.line;
  return typeof line === "number" ? ` at line ${line}` : "";
}

function nodeChildren(node: MarkdownNode): MarkdownNode[] {
  return Array.isArray(node.children) ? node.children : [];
}

function normalizedIdentifier(value: unknown): string {
  return typeof value === "string" ? value.toLowerCase().replace(/\s+/g, " ") : "";
}

export class MarkdownToTypst {
  private static readonly WIDE_TABLE_COLUMN_LIMIT = 20;
  private static readonly WIDE_TABLE_DATA_COLUMNS_PER_GROUP = 5;
  private readonly assets: DiagramAsset[] = [];

  getAssets(): DiagramAsset[] {
    return [...this.assets];
  }

  render(markdown: string): string {
    return this.renderParts(markdown).join("\n");
  }

  renderParts(markdown: string): string[] {
    const tree = markdownProcessor.parse(markdown) as unknown as MarkdownNode;
    const definitions = new Map<string, MarkdownNode>();
    const footnotes: MarkdownNode[] = [];

    for (const child of nodeChildren(tree)) {
      if (child.type === "definition") {
        definitions.set(normalizedIdentifier(child.identifier), child);
      }
      if (child.type === "footnoteDefinition") footnotes.push(child);
    }

    const blocks = nodeChildren(tree)
      .filter((child) => child.type !== "definition" && child.type !== "footnoteDefinition")
      .map((child) => this.renderBlock(child, definitions));

    for (const note of footnotes) {
      const id = String(note.identifier ?? note.label ?? "");
      blocks.push(
        `#block(above: 0.8em, below: 0.5em)[#text(size: 8pt, weight: "bold")[Footnote ${textExpr(id)}]${this.renderBlocks(nodeChildren(note), definitions)}]`
      );
    }
    return blocks.filter(Boolean);
  }

  renderInlineFragment(markdown: string): string {
    const tree = markdownProcessor.parse(markdown) as unknown as MarkdownNode;
    const definitions = new Map<string, MarkdownNode>();
    const children = nodeChildren(tree);
    for (const child of children) {
      if (child.type === "definition") {
        definitions.set(normalizedIdentifier(child.identifier), child);
      }
    }
    const blocks = children.filter(
      (child) => child.type !== "definition" && child.type !== "footnoteDefinition"
    );
    if (
      blocks.length === 1 &&
      blocks[0].type === "paragraph" &&
      !children.some((child) => child.type === "footnoteDefinition")
    ) {
      return this.renderInline(nodeChildren(blocks[0]), definitions);
    }
    return this.render(markdown);
  }

  private renderBlocks(nodes: MarkdownNode[], definitions: Map<string, MarkdownNode>): string {
    return nodes.map((node) => this.renderBlock(node, definitions)).filter(Boolean).join("\n");
  }

  private renderInline(nodes: MarkdownNode[], definitions: Map<string, MarkdownNode>): string {
    return nodes
      .map((node) => {
        const children = nodeChildren(node);
        const content = () => this.renderInline(children, definitions);
        switch (node.type) {
          case "text":
            return textExpr(String(node.value ?? "").replace(/\r?\n/g, " "));
          case "emphasis":
            return `#emph[${content()}]`;
          case "strong":
            return `#strong[${content()}]`;
          case "delete":
            return `#strike[${content()}]`;
          case "inlineCode":
            return `#raw(${typstString(String(node.value ?? ""))})`;
          case "inlineMath":
            if (isUnambiguousMath(String(node.value ?? ""))) {
              try {
                return `$${texToTypstMath(escapeMath(String(node.value ?? "")))}$`;
              } catch (error) {
                throw new Error(`Unsupported inline math${nodeLine(node)}: ${error instanceof Error ? error.message : String(error)}`);
              }
            }
            return textExpr(`$${String(node.value ?? "")}$`);
          case "break":
            return "#linebreak()";
          case "link":
            return this.renderLink(String(node.url ?? ""), children, definitions, node.title);
          case "linkReference": {
            const definition = definitions.get(normalizedIdentifier(node.identifier));
            if (!definition) {
              throw new Error(`Unresolved Markdown link reference "${String(node.identifier ?? "")}"${nodeLine(node)}.`);
            }
            return this.renderLink(
              String(definition.url ?? ""),
              children,
              definitions,
              definition.title
            );
          }
          case "image":
            return this.renderLink(
              String(node.url ?? ""),
              [{ type: "text", value: `Image: ${String(node.alt ?? "")}` }],
              definitions,
              node.title
            );
          case "footnoteReference":
            return `#super[${textExpr(String(node.label ?? node.identifier ?? ""))}]`;
          case "html":
            return textExpr(String(node.value ?? ""));
          default:
            throw new Error(`Unsupported Markdown inline node "${node.type}"${nodeLine(node)}.`);
        }
      })
      .join("");
  }

  private renderLink(
    url: string,
    children: MarkdownNode[],
    definitions: Map<string, MarkdownNode>,
    title: unknown
  ): string {
    const label = this.renderInline(children, definitions) || textExpr(url);
    const titleNote = typeof title === "string" && title.length
      ? ` ${textExpr(`(${title})`)}`
      : "";
    return `#link(${typstString(url)})[${label}]${titleNote}`;
  }

  private renderBlock(node: MarkdownNode, definitions: Map<string, MarkdownNode>): string {
    const children = nodeChildren(node);
    switch (node.type) {
      case "paragraph":
        return `#block(above: 0pt, below: 0.55em)[${this.renderInline(children, definitions)}]`;
      case "heading": {
        const depth = Math.max(1, Math.min(6, Number(node.depth ?? 1)));
        return `#heading(level: ${depth})[${this.renderInline(children, definitions)}]`;
      }
      case "blockquote":
        return `#block(inset: (left: 10pt, right: 7pt, top: 6pt, bottom: 6pt), stroke: (left: 2pt + rgb("#284b70")), fill: rgb("#f3f6f8"))[${this.renderBlocks(children, definitions)}]`;
      case "list":
        return this.renderList(node, definitions);
      case "table":
        return this.renderTable(node, definitions);
      case "code":
        return this.renderCode(node);
      case "math":
        try {
          return `#align(center)[$\n${texToTypstMath(escapeMath(String(node.value ?? "")))}\n$]`;
        } catch (error) {
          throw new Error(`Unsupported block math${nodeLine(node)}: ${error instanceof Error ? error.message : String(error)}`);
        }
      case "thematicBreak":
        return `#block(above: 0.5em, below: 0.8em)[#line(length: 100%, stroke: 0.7pt + rgb("#c7d0d9"))]`;
      case "html":
        return `#block(above: 0pt, below: 0.55em)[${textExpr(String(node.value ?? ""))}]`;
      case "definition":
      case "footnoteDefinition":
        return "";
      default:
        throw new Error(`Unsupported Markdown block node "${node.type}"${nodeLine(node)}.`);
    }
  }

  private renderList(node: MarkdownNode, definitions: Map<string, MarkdownNode>): string {
    const items = nodeChildren(node).map((item) => {
      if (item.type !== "listItem") {
        throw new Error(`Unsupported node "${item.type}" inside a Markdown list${nodeLine(item)}.`);
      }
      const checked = item.checked;
      const checkbox =
        checked === true ? textExpr("[x] ") : checked === false ? textExpr("[ ] ") : "";
      return `[${checkbox}${this.renderBlocks(nodeChildren(item), definitions)}]`;
    });
    const ordered = node.ordered === true;
    const list = ordered
      ? `#enum(start: ${Number.isInteger(node.start) ? Number(node.start) : 1}, ${items.join(", ")})`
      : `#list(${items.join(", ")})`;
    return `#block(above: 0.25em, below: 0.6em)[${list}]`;
  }

  private renderTable(node: MarkdownNode, definitions: Map<string, MarkdownNode>): string {
    const rows = nodeChildren(node);
    if (!rows.length) return "";
    const columnCount = Math.max(
      Array.isArray(node.align) ? node.align.length : 0,
      ...rows.map((row) => nodeChildren(row).length)
    );
    if (columnCount < 1) throw new Error(`Markdown table has no columns${nodeLine(node)}.`);
    const tableRows = rows.map((row) => {
      if (row.type !== "tableRow") {
        throw new Error(`Unsupported node "${row.type}" inside a Markdown table${nodeLine(row)}.`);
      }
      const rowCells = nodeChildren(row);
      if (rowCells.length > columnCount) {
        throw new Error(`Markdown table row has ${rowCells.length} cells; expected at most ${columnCount}${nodeLine(row)}.`);
      }
      return Array.from({ length: columnCount }, (_, columnIndex) => {
        const cell = rowCells[columnIndex];
        if (!cell) return "";
        if (cell.type !== "tableCell") {
          throw new Error(`Unsupported node "${cell.type}" inside a Markdown table${nodeLine(cell)}.`);
        }
        return this.renderInline(nodeChildren(cell), definitions);
      });
    });
    const sourceAlignments = Array.isArray(node.align)
      ? node.align.map((value) =>
          value === "left" || value === "right" || value === "center" ? value : "left"
        )
      : Array.from({ length: columnCount }, () => "left");
    const renderGroup = (columnIndexes: number[], label?: string): string => {
      const cells = tableRows.flatMap((row, rowIndex) =>
        columnIndexes.map((columnIndex) => {
          const content = row[columnIndex] ? `[${row[columnIndex]}]` : "[]";
          return rowIndex === 0 ? `[#strong${content}]` : content;
        })
      );
      const alignments = columnIndexes.map((index) => sourceAlignments[index] ?? "left");
      const caption = label
        ? `#text(size: 7.5pt, weight: "bold", fill: rgb("#586675"))[${textExpr(label)}]#v(3pt)`
        : "";
      return `#block(above: 0.55em, below: 0.8em)[${caption}#table(columns: ${columnIndexes.length}, align: (${alignments.join(", ")}), inset: 4pt, stroke: 0.45pt + rgb("#c7d0d9"), ${cells.join(", ")})]`;
    };

    if (columnCount < MarkdownToTypst.WIDE_TABLE_COLUMN_LIMIT || columnCount <= 1) {
      return renderGroup(Array.from({ length: columnCount }, (_, index) => index));
    }

    // The first column identifies each row, so repeat it in every compact
    // group. The remaining source columns are emitted in order and never drop
    // cells; each group gets the original header row and an explicit range.
    const dataColumnCount = columnCount - 1;
    const groupCount = Math.ceil(
      dataColumnCount / MarkdownToTypst.WIDE_TABLE_DATA_COLUMNS_PER_GROUP
    );
    const groups: string[] = [];
    for (let start = 1, groupIndex = 0; start < columnCount; ) {
      const end = Math.min(
        columnCount,
        start + MarkdownToTypst.WIDE_TABLE_DATA_COLUMNS_PER_GROUP
      );
      const dataStart = start;
      const dataEnd = end - 1;
      const indexes = [0, ...Array.from({ length: end - start }, (_, offset) => start + offset)];
      const label =
        `Column group ${groupIndex + 1} of ${groupCount} · data columns ${dataStart}–${dataEnd} of ${dataColumnCount}`;
      groups.push(renderGroup(indexes, label));
      start = end;
      groupIndex++;
    }
    return groups.join("\n");
  }

  private renderCode(node: MarkdownNode): string {
    const language = typeof node.lang === "string" ? node.lang.trim().toLowerCase() : "";
    const source = String(node.value ?? "");
    if (language === "visual" || language === "gantt" || language === "memmap" || language === "bits") {
      let diagram: ReturnType<typeof renderDiagram>;
      try {
        diagram = renderDiagram(language, source);
      } catch (error) {
        throw new Error(
          `Unsupported ${language} diagram${nodeLine(node)}: ${error instanceof Error ? error.message : String(error)}`
        );
      }
      if (!diagram) throw new Error(`No renderer is registered for diagram fence "${language}"${nodeLine(node)}.`);
      const filename = `diagram-${this.assets.length + 1}.svg`;
      this.assets.push({ filename, svg: diagram.svg });
      return `#block(above: 0.65em, below: 0.8em, fill: rgb("#f8fafb"), stroke: 0.6pt + rgb("#c7d0d9"), radius: 4pt, inset: 8pt)[#text(size: 8pt, weight: "bold", fill: rgb("#586675"))[${textExpr(diagram.title)}]#v(4pt)#image(${typstString(filename)}, width: 100%)]`;
    }

    const label = language ? `#text(size: 7.5pt, weight: "bold", fill: rgb("#586675"))[${textExpr(language)}]#v(3pt)` : "";
    return `#block(above: 0.55em, below: 0.8em, fill: rgb("#f3f6f8"), stroke: 0.4pt + rgb("#d5dce3"), radius: 3pt, inset: 7pt)[${label}#raw(${typstString(source)}, block: true)]`;
  }
}
