---
name: emil
description: "Design-engineering guidance for product UI: color (OKLCH, contrast), typography, motion and animation, forms and inputs, interaction timing, shadows and surfaces, touch and accessibility, polish passes, UI code review, de-slopping AI-looking design, and prototyping several directions. Use when building, styling, polishing or reviewing interface code."
---

# Emil design skills

This skill routes to Emil's design skills. They are installed by `npx @aiforui/install@latest` and updated in place, so read them by path. Claude Code hides them from the skill list with `skillOverrides` in `~/.claude/settings.json`.

Pick the one or two that match the task, then read the file. Paths inside a skill file are relative to that skill's folder.

| Task | Read |
| --- | --- |
| Colors, palettes, OKLCH, contrast, dark mode, Tailwind theme tokens | `~/.agents/skills/emil-color/SKILL.md` |
| Fonts, type scale, leading, tracking, wrapping, truncation | `~/.agents/skills/emil-typography/SKILL.md` |
| Motion: when to animate, easing, duration, springs, enter and exit | `~/.agents/skills/emil-animations/SKILL.md` |
| Delays, thresholds, hover intent, drag, timers in tooltips, sheets, sliders, toasts | `~/.agents/skills/emil-interaction-details/SKILL.md` |
| Forms, inputs, buttons, validation timing, submit and loading states | `~/.agents/skills/emil-forms-and-inputs/SKILL.md` |
| Shadows, borders, gradients, depth, nested radii, dark-mode surfaces | `~/.agents/skills/emil-surfaces/SKILL.md` |
| Tap targets, hover against touch, focus, aria labels, reduced motion, iOS Safari | `~/.agents/skills/emil-touch-and-accessibility/SKILL.md` |
| Polish pass: font rendering, layout shift, states, hit areas, z-index, empty states | `~/.agents/skills/emil-ui-polish/SKILL.md` |
| Review a UI diff, generated component or PR | `~/.agents/skills/emil-ui-review/SKILL.md` |
| A screen looks AI-generated or generic | `~/.agents/skills/emil-unslop-design/SKILL.md` |
| Build several different versions behind a live picker | `~/.agents/skills/emil-prototype/SKILL.md` |

To check that this table covers every installed skill, run `~/.agents/skills/emil/check.sh`.
