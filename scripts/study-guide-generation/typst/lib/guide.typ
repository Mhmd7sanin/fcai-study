// ============================================================================
// QB Visual Study Guide — shared Typst template
// Usage (in a guide file):
//   #import "lib/guide.typ": *
//   #show: guide-doc.with(
//     chapter-label: "Chapter 1",
//     title: "Computer Abstractions and Technology",
//     range: "Sections 1.1–1.11",
//     description: "...",
//     lectures: "Lectures 01–02",
//     exam-matters: "...",
//   )
//   == 1.1 Introduction
//   ...
// Always compile with:
//   typst compile scripts/study-guide-generation/typst/<guide>.typ <out.pdf>
// ============================================================================

#let g-ink = rgb("#1c1b18")
#let g-muted = rgb("#6b675f")
#let g-accent = rgb("#1f3a5f")
#let g-accent-soft = rgb("#eef2f7")
#let g-warm = rgb("#fbf4ec")
#let g-rust = rgb("#a24a1f")
#let g-rule = rgb("#d9d5cc")
#let g-green = rgb("#2f5d50")
#let g-green-soft = rgb("#eef5f1")

#let guide-doc(
  chapter-label: "Chapter",
  title: "Study Guide",
  range: "",
  description: "",
  lectures: "",
  exam-matters: "",
  course-label: "Computer Architecture and Organization",
  source-title: "Computer Organization and Design, 5th ed.",
  source-authors: "Patterson & Hennessy",
  body,
) = {
  set document(title: title, author: "QB Study Guides — FCAI Year 3")
  set text(font: "Libertinus Serif", size: 10.5pt, fill: g-ink, lang: "en")
  set par(justify: true, leading: 0.72em, spacing: 1.02em)
  show math.equation: set text(font: "New Computer Modern Math")

  set page(
    paper: "a4",
    margin: (x: 19mm, top: 19mm, bottom: 19mm),
    footer: context {
      set text(size: 8pt, fill: g-muted)
      grid(
        columns: (1fr, auto),
        [#chapter-label · Visual Study Guide · QB FCAI 3],
        [Page #counter(page).display()],
      )
      v(-4pt)
      line(length: 100%, stroke: 0.4pt + g-rule)
    },
  )

  show heading.where(level: 1): it => block(above: 1.5em, below: 0.85em, width: 100%)[
    #text(font: "New Computer Modern", size: 16.5pt, weight: "bold", fill: g-accent)[#it.body]
    #v(-0.3em)
    #line(length: 100%, stroke: 0.8pt + g-rule)
  ]
  show heading.where(level: 2): it => block(above: 1.15em, below: 0.5em)[
    #text(font: "New Computer Modern", size: 12.5pt, weight: "bold", fill: g-ink)[#it.body]
  ]
  show heading.where(level: 3): it => block(above: 0.9em, below: 0.35em)[
    #text(size: 10.5pt, weight: "bold", style: "italic", fill: g-ink)[#it.body]
  ]
  show figure.caption: set text(size: 8.5pt, fill: g-muted)
  show figure.caption: it => align(center)[#it.supplement #it.counter.display(it.numbering): #it.body]

  // ---- Cover ---------------------------------------------------------------
  page(footer: none)[
    #set par(justify: false)
    #text(font: "DejaVu Sans", size: 8pt, fill: g-accent)[
      #upper[#course-label] \ #h(0.4em) Visual Study Guide
    ]
    #v(1fr)
    #text(font: "DejaVu Sans", size: 9pt, fill: g-muted)[#upper[#chapter-label]]
    #v(0.35em)
    #text(font: "New Computer Modern", size: 34pt, weight: "bold", fill: g-ink)[#title]
    #v(0.5em)
    #line(length: 34mm, stroke: 1.6pt + g-accent)
    #v(0.8em)
    #if range != "" [
      #text(font: "DejaVu Sans", size: 9pt, fill: g-accent)[#range]
      #v(0.6em)
    ]
    #if description != "" [
      #block(width: 82%)[#text(size: 12pt, fill: g-muted)[#description]]
      #v(0.8em)
    ]
    #v(1fr)
    #block(width: 100%, stroke: (top: 0.6pt + g-rule), inset: (top: 8pt))[
      #grid(
        columns: (1fr, 1fr),
        row-gutter: 5pt,
        [#text(font: "DejaVu Sans", size: 7.5pt, fill: g-muted)[#upper[Primary source]] \
         #text(size: 9.5pt)[#source-title] \
         #text(size: 9.5pt)[#source-authors]],
        [#text(font: "DejaVu Sans", size: 7.5pt, fill: g-muted)[#upper[Course alignment]] \
         #if lectures != "" [#text(size: 9.5pt)[#lectures] \ ] \
         #text(size: 9.5pt)[Syllabus sections #range]],
      )
    ]
  ]

  // ---- Table of contents ----------------------------------------------------
  page[
    #text(font: "New Computer Modern", size: 15pt, weight: "bold", fill: g-accent)[Contents]
    #v(0.3em)
    #line(length: 100%, stroke: 0.8pt + g-rule)
    #v(0.6em)
    #show outline.entry.where(level: 1): set text(size: 10.5pt, weight: "bold")
    #show outline.entry.where(level: 2): set text(size: 9.5pt, fill: g-muted)
    #outline(depth: 2, title: none)
    #if exam-matters != "" [
      #v(1fr)
      #block(width: 100%, inset: 12pt, fill: g-accent-soft, stroke: (left: 2.2pt + g-accent), radius: 2pt)[
        #text(font: "DejaVu Sans", size: 7.2pt, weight: "bold", fill: g-accent)[#upper[How this chapter is examined]]
        #v(0.35em)
        #text(size: 9.8pt)[#exam-matters]
      ]
    ]
  ]
  pagebreak()

  body
}

// ---- Components -------------------------------------------------------------

#let lbl(txt, color: g-accent) = text(font: "DejaVu Sans", size: 7pt, weight: "bold", fill: color)[#upper(txt)]

#let definition(title: "Definition", body) = block(
  width: 100%,
  breakable: true,
  inset: (x: 12pt, y: 8pt),
  radius: 2pt,
  fill: g-accent-soft,
  stroke: (left: 2.4pt + g-accent),
)[
  #lbl(title, color: g-accent)
  #v(0.15em)
  #body
]

#let keypoint(body) = block(
  width: 100%,
  breakable: true,
  inset: (x: 12pt, y: 8pt),
  radius: 2pt,
  fill: g-green-soft,
  stroke: (left: 2.4pt + g-green),
)[
  #lbl("Key idea", color: g-green)
  #v(0.15em)
  #body
]

#let example(title: "Worked example", body) = block(
  width: 100%,
  breakable: true,
  inset: (x: 12pt, y: 9pt),
  radius: 2pt,
  fill: g-warm,
  stroke: (left: 2.4pt + g-rust),
)[
  #lbl("Worked example" + if title != "" [ · #title], color: g-rust)
  #v(0.25em)
  #body
]

#let exam-note(body) = block(
  width: 100%,
  breakable: true,
  inset: (x: 12pt, y: 8pt),
  radius: 2pt,
  stroke: (left: 2.4pt + g-accent),
  fill: g-accent-soft,
)[
  #lbl("How it appears in the exam", color: g-accent)
  #v(0.15em)
  #text(size: 9.8pt)[#body]
]

#let pitfall(body) = block(
  width: 100%,
  breakable: true,
  inset: (x: 12pt, y: 8pt),
  radius: 2pt,
  stroke: 0.6pt + g-rule,
  fill: rgb("#faf7f2"),
)[
  #lbl("Common pitfall", color: g-rust)
  #v(0.15em)
  #text(size: 9.8pt)[#body]
]

#let source-note(body) = block(above: 0.4em, below: 0.8em)[
  #text(font: "DejaVu Sans", size: 7.6pt, fill: g-muted)[#body]
]

#let diagram(body, caption: none, width: 100%) = figure(
  kind: "diagram",
  supplement: [Figure],
  caption: caption,
  {
    block(
      width: 100%,
      breakable: false,
      inset: (x: 10pt, y: 10pt),
      radius: 2pt,
      stroke: 0.6pt + g-rule,
      fill: white,
    )[#body]
  },
)

#let data-table(columns: auto, header: (), rows: ()) = {
  let cols = if type(columns) == int { (1fr,) * columns } else { columns }
  table(
    columns: cols,
    align: left + horizon,
    stroke: 0.5pt + g-rule,
    inset: (x: 6pt, y: 5pt),
    fill: (_, row) => if row == 0 { g-accent-soft } else { white },
    ..if header.len() > 0 {
      (
        table.header(
          ..header.map(c => text(font: "DejaVu Sans", size: 7.6pt, weight: "bold", fill: g-accent, c)),
        ),
      )
    } else { () },
    ..rows.flatten().map(c => text(size: 9.3pt, c)),
  )
}

// Bit-field diagram: fields = (("31–26", "op", 6), ("25–21", "rs", 5), ...)
#let field-row(fields) = {
  grid(
    columns: fields.map(f => f.at(2) * 1fr),
    gutter: 2.5pt,
    ..fields.map(f => block(
      width: 100%,
      stroke: 0.6pt + g-accent,
      radius: 1.5pt,
      inset: (x: 2pt, y: 4pt),
    )[
      #align(center)[
        #text(font: "DejaVu Sans", size: 6.6pt, fill: g-muted)[#f.at(0)] \
        #text(font: "DejaVu Sans Mono", size: 8.8pt, weight: "bold", fill: g-accent)[#f.at(1)]
      ]
    ]),
  )
}

// Small pipeline / datapath stage chip
#let stage(name, fill: g-accent-soft, stroke-color: g-accent) = box(
  inset: (x: 7pt, y: 4pt),
  radius: 2pt,
  stroke: 0.7pt + stroke-color,
  fill: fill,
)[
  #text(font: "DejaVu Sans", size: 8pt, weight: "bold", fill: stroke-color)[#name]
]

// Simple arrow chip between stages (text arrow)
#let arrow = box(inset: (x: 3pt))[#text(size: 10pt, fill: g-muted)[→]]

#let code-block(code, lang: none) = block(
  width: 100%,
  inset: (x: 10pt, y: 8pt),
  radius: 2pt,
  fill: rgb("#f6f4ef"),
  stroke: 0.5pt + g-rule,
)[
  #show raw.where(block: true): set block(fill: none, inset: 0pt, stroke: none)
  #set text(font: "Cascadia Mono", size: 8.6pt)
  #raw(code, lang: lang, block: true)
]
