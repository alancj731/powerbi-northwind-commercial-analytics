# Design system

Theme file: [`theme/northwind-portfolio-theme.json`](../theme/northwind-portfolio-theme.json)
(View → Themes → Browse for themes).

## Colour

### Categorical (series) palette, in this fixed order

| Slot | Hex | Used for |
|---|---|---|
| 1 | `#257de0` blue | Primary series, single-series charts, "current period" |
| 2 | `#f47230` orange | Second series (e.g. prior year, target) |
| 3 | `#00b894` aqua | |
| 4 | `#f2a600` yellow | |
| 5 | `#ee7fac` magenta | |
| 6 | `#008a17` green | |
| 7 | `#6a4ce2` violet | |
| 8 | `#ec4647` red | |

The order is the colour-vision-deficiency safety mechanism. It was validated with a palette checker:
worst adjacent CVD ΔE 11.8 and normal-vision ΔE 20.5 on white, so it passes. Rules that follow from that check:

* **Assign hues in order, never cycle.** There are exactly 8 categories in Northwind. Anything with
  more series folds into "Others" (see the Top N + Others pattern) or uses small multiples.
* **Scatter plots and maps use at most 3 colours.** With every pair on screen at once, only the first three
  slots stay distinguishable for colour-blind readers. Use one colour plus a slicer highlight instead.
* **Slots 2–5 are below 3:1 contrast on white.** Charts that use them need **visible data labels or a table
  view** (the Trends page has a chart/table bookmark toggle).
* **Colour follows the entity, not its rank.** Beverages is always slot 1. Filtering never repaints the survivors.

### Sequential and diverging

* **Sequential** (heat maps, cohort matrix): one hue, light → dark `#cce3fd` → `#0e3d7e`.
* **Diverging** (YoY %, penetration index): red `#dc3c3d` ← grey `#efefef` (midpoint = 0 % or 1.0) → blue `#257de0`.
  Never put a hue at the midpoint.

### Status (reserved, never used as a series colour)

| Status | Hex | Text-safe ink |
|---|---|---|
| Good | `#0aac23` | `#006c10` |
| Warning | `#fbb315` | `#b07800` |
| Critical | `#dc3c3d` | `#dc3c3d` |

Status is **always paired with an icon and a word** (▲ On target, ● Close, ▼ Below target). It's never shown by colour alone.

### Ink and surfaces

| Role | Hex |
|---|---|
| Page background | `#f9f9f9` |
| Visual background | `#ffffff`, 6 px radius, 1 px border `#e7e7e7`, no shadow |
| Primary text | `#191919` |
| Secondary text (axes, legends, subtitles) | `#666666` |
| Gridlines | `#e7e7e7` (value axis only) |

## Typography

Segoe UI throughout (the theme sets it). Titles 12 pt Semibold, labels 10 pt, KPI callouts 28 pt.
Numbers in tables use the default figures; there's no decorative font.

## Layout

* Canvas 1280 × 720, **8 px grid**, 16 px outer margins and gutters (View → Gridlines + Snap to grid).
* Header band 64 px: title, subtitle card, page navigator, filter toggle.
* Reading order: KPIs (top) → trend (middle) → breakdown/detail (bottom) → narrative.
* At most ~8 visuals per page. Anything more goes to a drillthrough or a tooltip page.

## Chart rules

* **No dual axes.** Sales vs target share one currency axis (turn the secondary axis off). The Pareto chart
  shows the cumulative % line alone with an 80 % constant line, instead of bars + % on two scales.
* Lines 2 px. Legends on top. Axis titles off when the chart title says it.
* Data labels selectively: last point, totals, or charts that use low-contrast slots.
* Every chart title states the measure and the comparison ("Monthly Sales vs prior year").

## Accessibility checklist

- [ ] Alt text on every visual (Format → General → Alt text; can be a measure).
- [ ] Tab order set (Selection pane → Tab order); decorative shapes hidden from tab order.
- [ ] No meaning by colour alone (icons and labels on status, legends on every multi-series chart).
- [ ] Table alternative for the main trend (bookmark toggle) and *Show as a table* works.
- [ ] Contrast: text ≥ 4.5:1, chart marks ≥ 3:1 or labelled.
- [ ] Check the whole report with keyboard only (Ctrl+F6 to the canvas, Tab between visuals).
