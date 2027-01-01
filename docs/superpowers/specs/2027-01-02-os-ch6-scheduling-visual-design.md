# OS Chapter 6 Scheduling Visualizer — Design

## Intent

Make context-switch overhead immediately distinct from idle time and process
execution, and let students tell apart all six supported processes in the
Gantt chart.

## Scope

- Keep the existing timeline layout and scheduling behavior.
- Give context-switch segments a dark, high-contrast striped fill and explicit
  `CS` labeling; leave idle segments visually neutral.
- Expand the shared visualizer tone sequence to six unique process colors.
- Add a compact legend under the scheduling chart for process colors and the
  context-switch marker.
- Keep text labels and the legend as meaning-bearing cues; color is not the
  only distinction.

## Approaches

1. **Chosen:** Extend the shared visualizer palette to six unique tones and add
   a timeline segment variant used only for context switches. This preserves
   the shared color system while keeping the switch treatment specific to the
   scheduling chart.
2. Keep all process colors and switch styling inside the scheduler. This
   limits impact, but duplicates palette rules already owned by the shared
   visualizer system.

## Visual direction

Palette roles: navy `#22252B`, rust `#A83B2A`, moss `#28644B`, gold `#806000`,
cobalt `#245AA6`, and violet `#7042A0`. Context-switch overhead uses a
charcoal base with light diagonal hatching and a visible `CS` label.

```text
CPU  [ P1 · navy ][//// CS ////][ P2 · rust ][ P3 · moss ][ P4 · gold ]
     P1   P2   P3   P4   P5   P6        CS = context-switch overhead
```

Keep the existing sans-serif typography, compact alignment, and chart
proportions. The only new structural element is a small wrapping legend beneath
the chart.

## Anti-goals

- No scheduling algorithm or timing changes.
- No full-page redesign or palette changes to the site's broader brand tokens.
- No reliance on color alone to identify processes or context-switch time.

## Validation

Test the six-tone sequence and the context-switch segment marker, run the
relevant web checks, then open the Chapter 6 visualizer locally and inspect
the updated chart in the browser.
