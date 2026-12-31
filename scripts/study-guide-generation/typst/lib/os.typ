// ============================================================================
// QB Visual Study Guide — Operating Systems shared helpers
// Usage (in an OS guide file):
//   #import "lib/os.typ": *
//   #show: os-guide-doc.with(
//     chapter-label: "Chapter 1",
//     title: "Introduction",
//     range: "Sections 1.1–1.12",
//     description: "...",
//     lectures: "Lecture 01",
//     exam-matters: "...",
//   )
// Everything from lib/guide.typ is re-exported (definition, keypoint, example,
// pitfall, exam-note, source-note, diagram, data-table, code-block, field-row,
// stage, arrow, colours g-*). OS-specific drawing helpers are defined below.
// ============================================================================

#import "guide.typ": *

// ---- OS cover wrapper -------------------------------------------------------
#let os-guide-doc(
  chapter-label: "Chapter",
  title: "Study Guide",
  range: "",
  description: "",
  lectures: "",
  exam-matters: "",
  body,
) = guide-doc(
  chapter-label: chapter-label,
  title: title,
  range: range,
  description: description,
  lectures: lectures,
  exam-matters: exam-matters,
  course-label: "Operating Systems",
  source-title: "Operating System Concepts, 9th ed.",
  source-authors: "Silberschatz, Galvin & Gagne",
  body,
)

// ---- Palette aliases for diagrams -------------------------------------------
#let o-ink = g-ink
#let o-muted = g-muted
#let o-blue = g-accent
#let o-blue-soft = g-accent-soft
#let o-warm = g-warm
#let o-rust = g-rust
#let o-green = g-green
#let o-green-soft = g-green-soft
#let o-rule = g-rule

// ---- Boxed node for diagrams ------------------------------------------------
// obox(title, body, fill: ..., sc: ...)  — small centered box with optional bold title
#let obox(title, body, fill: o-blue-soft, sc: o-blue, w: auto) = box(
  width: w,
  inset: (x: 6pt, y: 4pt),
  radius: 2pt,
  stroke: 0.75pt + sc,
  fill: fill,
)[
  #align(center)[
    #if title != "" [
      #text(font: "DejaVu Sans", size: 6.9pt, weight: "bold", fill: sc)[#title] \
    ]
    #text(size: 8pt)[#body]
  ]
]

// Pill (rounded label chip)
#let opill(label, fill: o-blue-soft, sc: o-blue) = box(
  inset: (x: 5pt, y: 2.5pt),
  radius: 2pt,
  stroke: 0.7pt + sc,
  fill: fill,
)[#text(font: "DejaVu Sans", size: 7.6pt, weight: "bold", fill: sc)[#label]]

// ---- Arrows ------------------------------------------------------------------
#let harr(label: none, w: 22pt) = box[
  #if label != none [#text(size: 7.2pt, fill: o-muted)[#label] #h(2pt)]
  #text(size: 11pt, fill: o-muted)[→]
]

#let varr(label: none, h: 8pt) = align(center)[
  #if label != none [
    #text(size: 7.2pt, fill: o-muted)[#label] \
  ]
  #text(size: 10pt, fill: o-muted)[↓]
]

// ---- Gantt bar for CPU scheduling timelines ----------------------------------
// segments: (("P1" , 3, o-blue-soft), ("P2", 2, o-warm), ...)  duration + fill
#let gantt(segments, axis: true) = {
  let total = segments.fold(0, (a, s) => a + s.at(1))
  block(width: 100%)[
    #grid(
      columns: segments.map(s => s.at(1) * 1fr),
      gutter: 1pt,
      ..segments.map(s => block(
        width: 100%,
        fill: s.at(2),
        stroke: 0.5pt + o-muted,
        inset: (y: 3pt),
        radius: 1pt,
      )[
        #align(center)[#text(font: "DejaVu Sans", size: 7.3pt, weight: "bold")[#s.at(0)]]
      ])
    )
    #if axis [
      #let starts = ()
      #let acc = 0
      #for s in segments { starts.push(acc); acc += s.at(1) }
      #grid(
        columns: segments.map(s => s.at(1) * 1fr) + (auto,),
        gutter: 1pt,
        ..starts.map(a => text(font: "DejaVu Sans", size: 6.4pt, fill: o-muted)[#a]),
        text(font: "DejaVu Sans", size: 6.4pt, fill: o-muted)[#total],
      )
    ]
  ]
}

// ---- Horizontal memory map ---------------------------------------------------
// parts: (("P1", 3, o-blue-soft), ("", 2, none)  -> unlabeled part renders dashed/free
#let membar(parts, h: 18pt) = grid(
  columns: parts.map(p => p.at(1) * 1fr),
  gutter: 1.5pt,
  ..parts.map(p => block(
    width: 100%,
    height: h,
    fill: if p.at(2) == none { white } else { p.at(2) },
    stroke: if p.at(0) == "" {
      (paint: o-muted, thickness: 0.6pt, dash: "dashed")
    } else {
      0.6pt + o-muted
    },
    radius: 1pt,
  )[
    #align(center + horizon)[#text(font: "DejaVu Sans", size: 7.2pt)[#p.at(0)]]
  ])
)

// ---- Process-state node ------------------------------------------------------
#let state-node(name, sub: "", fill: o-blue-soft, sc: o-blue) = obox(
  name, sub, fill: fill, sc: sc,
)

// ---- Small figure caption ----------------------------------------------------
#let ocap(txt) = align(center)[
  #text(font: "DejaVu Sans", size: 6.8pt, fill: o-muted)[#txt]
]
