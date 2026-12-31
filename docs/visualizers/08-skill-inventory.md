# 08 · Skill Inventory — Fetched for the Visualizer Feature

Fetched 2026-12-31 via the skills CLI (`npx skills find <query>` →
`npx skills add <owner/repo@skill> -y`), installed **project-locally**
into `.agents/skills/` (gitignored local-agent area, same convention
as `.agent/`/`.opencode/`). Install counts are as reported by the
CLI at fetch time. Rule applied: prefer ≥1K installs and
official/high-reputation sources; verify quality before trusting.

## Installed

| Skill (`@` source) | Installs | Why this feature needs it | Status |
|--------------------|----------|---------------------------|--------|
| `motiondivision/ai-kit@motion` | 2.4K | Official Motion (animation lib) entry skill | ⚠️ Pointer skill: real guidance is served by Motion's MCP server (`motion://skills`). MCP not connected in the research env — run `npx motion-ai` at Sprint-1 kickoff to wire it. Until then doc 01/02 rules govern. |
| `vercel-labs/agent-skills@vercel-react-best-practices` | 1M | Vercel's React/Next.js performance rules (bundle, re-render, waterfalls) — guards the lazy-chunk budget | ✅ Ready |
| `affaan-m/ecc@motion-patterns` | 11K | Production Motion patterns for React/Next (layout, springs, exit) | ✅ Ready |
| `freshtechbro/claudedesignskills@motion-framer` | 8.2K | motion/framer-motion component recipes: variants, gestures, `layout`, `AnimatePresence` | ✅ Ready |
| `affaan-m/ecc@react-performance` | 10.6K | 70-rule React perf checklist adapted from Vercel's — sprint-gate companion | ✅ Ready |

Verify locally anytime: `ls .agents/skills/` →
`motion`, `motion-framer`, `motion-patterns`, `react-performance`,
`vercel-react-best-practices`.

## Strong candidates (not installed — install at first relevant sprint)

| Skill | Installs | Use when |
|-------|----------|----------|
| `affaan-m/ecc@motion-advanced` | 10.9K | Sprint 1 if FLIP/layout cases get hairy |
| `mindrally/skills@framer-motion` | 3.3K | Second opinion on Motion API choices |
| `dylantarre/animation-principles@framer-motion` | 2K | Timing/easing rationale for step weights |
| `freshtechbro/claudedesignskills@react-spring-physics` | 3.1K | **Only if** the react-spring fallback (doc 02) is triggered |
| `giuseppe-trisciuoglio/developer-kit@nextjs-performance` | 5.4K | Bundle-budget audits beside Vercel's rules |
| `wshobson/agents@nextjs-app-router-patterns` | 36.7K | Route/dynamic chunk architecture questions (Next 16 docs still win) |
| `heygen-com/hyperframes@hyperframes` | 2.1M | Video-generation ecosystems — surfaced by "svg animation visualization" search; **rejected for this feature** (wrong problem: rendered video ≠ scrubbable player) |

## Honest gaps (searched, nothing ≥1K-install quality found)

| Need | Best found | Decision |
|------|-----------|----------|
| D3.js visualization | `calesthio/generative-media-skills@d3-animated-data-visualization` (257), `openai/plugins@d3-data-visualization` (77) | **No install.** Our d3 use is one call (`tree()`) behind an adapter — doc 01 §7 documents the contract instead. |
| Animation accessibility (`prefers-reduced-motion`, SR announcements) | all results < 600 installs (`connorads/dotfiles@web-animation-design` 522 is best) | **No install.** Hard rules pinned in doc 01 §11; revisit if a ≥1K skill appears. |
| Algorithm/data-structure visualization pedagogy | no dedicated skill surfaced | **Author project-local skill** `visualizer-engine` in Sprint 1–2 (doc 07): encodes docs 01+03 so future agents generate machines to spec. This is the durable asset. |

## Search log (queries run, top hit counts)

- `svg animation visualization` → hyperframes 2.1M (rejected, above),
  motion/framer results below threshold except official pointer
- `framer motion animation react` → motion-framer 8.2K ✅,
  motion-patterns ecosystem 11K/10.9K ✅, `motiondivision/ai-kit@motion` ✅
- `d3 data visualization charts` → max 257 installs (gap, above)
- `react performance bundle` → vercel-react-best-practices 1M ✅,
  react-performance 10.6K ✅
- `web accessibility animation prefers-reduced-motion` → max 522 (gap)
- `nextjs react patterns` → vercel-react-best-practices ✅,
  nextjs-app-router-patterns 36.7K (candidate)

## Maintenance

Re-run the five searches at Sprint-1 kickoff (doc 07 ritual);
install `motion-advanced` if Sprint 1's FLIP work warrants it;
delete this file's "candidates" when installed. Skills are
conventions, not dependencies — nothing in `web/` imports them.
