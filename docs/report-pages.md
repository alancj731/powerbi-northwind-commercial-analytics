# Report pages: build specification

Canvas **1280 × 720 (16:9)**. Every analysis page uses the same template (Phase 5 of the guide):

```
 0 ┌────────────────────────────────────────────────────────────────────────────────────────┐
   │ PAGE TITLE                             [Page navigator ......................] [≡ Filters] │  header 64 px
   │ [Page Subtitle] (card)                                          [Last Refresh Label]    │
64 ├────────────────────────────────────────────────────────────────────────────────────────┤
   │                                                                                        │
   │   body: 16 px outer margin, 16 px gutters, 8 px grid                                    │
   │                                                                                        │
720└────────────────────────────────────────────────────────────────────────────────────────┘
   Filter panel (hidden by default, toggled by bookmarks): Date range · Market · Category · Currency
```

The *advanced feature* column of each table lists the skill each visual demonstrates.
The DAX for every measure is in [`/dax`](../dax).

---

## 1. Home

**Purpose:** landing page, story, navigation.

```
┌──────────────────────────────────────────────────────────────┐
│  Northwind Traders · Global Commercial Analytics              │
│  one-paragraph description of the business + the questions    │
│  [KPI] Sales  [KPI] Orders  [KPI] Customers  [KPI] On-time %   │
│  ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐              │
│  │Executive│ │ Trends  │ │Customers│ │Products │  ← buttons     │
│  └─────────┘ └─────────┘ └─────────┘ └─────────┘              │
│  ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐              │
│  │ Markets │ │  Team   │ │  Ops    │ │ Profit  │              │
│  └─────────┘ └─────────┘ └─────────┘ └─────────┘              │
│  (i) About this report        Built by <you> · <links>        │
└──────────────────────────────────────────────────────────────┘
```

| Visual | Fields / settings | Advanced feature |
|---|---|---|
| Card (new), 4 cards | `[Sales Amount]`, `[Orders]`, `[Active Customers]`, `[On-Time Ship %]` | New card visual with multiple callouts |
| 8 buttons | Action → Page navigation; icon + text; hover state | Button states |
| Info button | Action → Bookmark "About – open" (overlay group in Selection pane) | Bookmarks + selection pane |

---

## 2. Executive Summary

**Questions:** How are we doing vs last year and vs target? What should I look at?

```
┌──────────────┬──────────────┬──────────────┬──────────────┬──────────────┬──────────────┐
│ Sales        │ Orders       │ Avg Order    │ Active Cust. │ Attainment % │ On-time %    │
│ ▲ +x% YoY    │              │              │              │ ● status     │              │
├──────────────┴──────────────┴──────────────┴─────┬────────┴──────────────┴──────────────┤
│ [Metric Selector ▼]  Monthly <metric> vs PY       │ Sales vs Target by month             │
│ line: Current & PY (calc group in Legend)         │ columns = Sales, line = Target       │
├───────────────────────────────────────────────────┼──────────────────────────────────────┤
│ Small multiples: monthly Sales by Market          │ [Dimension Selector ▼] bar chart     │
├───────────────────────────────────────────────────┴──────────────────────────────────────┤
│ Executive Narrative (card, word wrap)                                                    │
└──────────────────────────────────────────────────────────────────────────────────────────┘
```

| Visual | Fields / settings | Advanced feature |
|---|---|---|
| Card (new) ×6 | Values: `[Sales Amount]`, `[Orders]`, `[Avg Order Value]`, `[Active Customers]`, `[Target Attainment %]`, `[On-Time Ship %]`. Reference label on Sales: `[Sales YoY %]`, font colour fx → `[Color YoY]`. Reference label on Attainment: `[Target Attainment Status]` | Reference labels, measure-driven colour |
| Line chart | X `Date[Year Month]`, Y `Metric Selector`, Legend `Time Intelligence[Period]`, visual filter Period ∈ {Current, PY}. Title fx → `[Trend Chart Title]` | **Field parameter × calculation group**, dynamic title |
| Line and clustered column | X `Date[Year Month]`, columns `[Sales Amount]`, line `[Target Amount]`. **Turn off the secondary Y axis** so both share one scale | Different-grain fact on one axis |
| Line chart, small multiples | X `Date[Year Month]`, Y `[Sales Amount]`, Small multiples `Country[Market]` | Small multiples |
| Bar chart | Y `Dimension Selector`, X `[Sales Amount]` | Field parameter for dimensions |
| Card (classic) | `[Executive Narrative]`, word wrap on | DAX-generated narrative (Smart Narrative isn't allowed with OLS) |

✅ **Checkpoint (USD, no filters):** Sales 1,265,793.04 · Orders 830 · AOV ≈ 1,525.05 · Active customers 89.

---

## 3. Sales Trends

**Questions:** Is growth accelerating? Which categories drive the change, and is it price or volume?

| Visual | Fields / settings | Advanced feature |
|---|---|---|
| Matrix | Rows `Product[Category]` › `Product[Product Name]`; Columns `Time Intelligence[Period]` (filter: Current, PY, YoY Change, YoY %, YTD, PY YTD); Values `[Sales Amount]` | **Calculation group** with dynamic format string (YoY % shows %, the others currency) |
| Line chart | X `Date[Year Month]`; Y `[Sales Amount]`, `[Sales 3M Moving Avg]` | `WINDOW` function |
| Area chart | X `Date[Year Month]`; Y `[Sales Running Total]` | `WINDOW` running total |
| Column chart | X `Date[Year Month]`; Y `[Sales MoM %]`; column colour fx → Rules: < 0 red `#dc3c3d`, ≥ 0 green `#008a17` | `OFFSET` function, rule-based formatting |
| Waterfall | Category `PVM Step[Step]`; Y `[PVM Value]`. Page filter: `Date[Year Month Number]` 202507–202512 (default) | **Price-volume-mix bridge** |
| Matrix (heat map) | Rows `Date[Day Name]`, Columns `Date[Month Short]`, Values `[Orders]`; background colour scale (sequential blue) | Calendar heat map |
| Ribbon chart | X `Date[Year Quarter]`, Legend `Product[Category]`, Y `[Sales Amount]` | Rank changes over time |
| Bookmark pair | "Chart view" / "Table view" toggle on the line chart area | Accessible table alternative |

✅ **Checkpoint:** the PVM waterfall total for Jul–Dec 2025 equals Sales Jul–Dec 2025, and its first bar equals Sales Jul–Dec 2024 (208,083.97 in USD).

---

## 4. Customers

**Questions:** Are we acquiring and keeping customers? How concentrated is revenue? Who needs attention?

| Visual | Fields / settings | Advanced feature |
|---|---|---|
| Card (new) ×4 | `[Active Customers]`, `[New Customers]`, `[Returning Customers]`, `[Top 20% Customers Sales Share]` | — |
| Stacked column | X `Date[Year Quarter]`; Y `[New Customers]`, `[Returning Customers]` | New vs returning pattern |
| Matrix (cohort) | Rows `Customer[Cohort Month]` (format `mmm yyyy`), Columns `Cohort Offset[Months Since First Order]`, Values `[Cohort Retention %]`; background colour scale white → `#1757ac` | **Cohort retention analysis** |
| Bar chart | Y `Customer[RFM Segment]` (sorted by segment order), X `[Customer Count]`, tooltip `[Sales Amount]` | RFM segmentation (built in Power Query) |
| Line chart (Pareto) | X `Customer[Customer Name]` sorted by `[Sales Amount]` desc (add it to Tooltips), Y `[Customer Cumulative Share %]`; Analytics → constant line 80% | Pareto without a dual axis |
| Table | `Country[Flag URL]`, `Customer[Customer Name]`, `Customer[RFM Segment]`, `[Sales Amount]`, `[Orders]`, `Customer[Last Order Date]`; drillthrough → *Customer Detail* | Image URL column, drillthrough |

✅ **Checkpoint:** New customers 2024 / 2025 / 2026 = 67 / 21 / 1. Top-20 % share (all dates) = 60.1 %.

---

## 5. Products & Basket

**Questions:** Which products matter (ABC)? What do customers buy together?

| Visual | Fields / settings | Advanced feature |
|---|---|---|
| Slicer | `Top N[Top N]` (single value) | What-if parameter |
| Bar chart | Y `Product Ranking Axis[Product Name]`; X `[Sales (Top N + Others)]`; Tooltips `[Top N Sort Key]`; sort by `[Top N Sort Key]` desc | **Top N + Others** with a disconnected axis |
| Table | `Product[Product Name]`, `Product[Category]`, `[Sales Amount]`, `[Product Cumulative Share %]`, `[ABC Class]` (background rules: A blue, B light blue, C grey), `[Product Sales Rank]` | Dynamic ABC, `RANK` |
| Slicer (dropdown, single select) | `Product[Product Name]` "Pick a product" | — |
| Table (basket) | `Basket Product[Basket Product]`, `[Basket Orders (Both)]`, `[Basket Confidence %]`, `[Basket Lift]` (data bars); visual filter `[Basket Orders (Both)]` > 0; sort by Lift | **Market-basket analysis** |
| Scatter | X `[Avg Net Unit Price]`, Y `[Quantity]`, Size `[Sales Amount]`, Values `Product[Product Name]` (one colour; highlight with the category slicer) | Price/volume positioning |

Report-page tooltip *TT Product* is attached to the bar chart and the scatter.

✅ **Checkpoint:** #1 product Côte de Blaye 141,396.73. With Top N = 10, Others + the 10 bars = total sales.

---

## 6. Markets

**Questions:** Where do we sell relative to the size of each economy? Where is the white space?

| Visual | Fields / settings | Advanced feature |
|---|---|---|
| Azure Map (bubble layer) | Location `Country[Country]`, Latitude/Longitude, Size `[Sales Amount]`, colour fx gradient on `[Market Penetration Index]` (diverging: red < 1 < blue, centre 1 grey) | External data blended into the map, diverging scale |
| Scatter | X `[GDP per Capita (USD)]`, Y `[Sales per 1M Population]`, Size `[Sales Amount]`, Values `Country[Country]`, Play axis `Date[Year]` | Macro × internal data, play axis |
| Table | `Country[Flag URL]`, `Country[Country]`, `Country[Income Level]`, `[Population]`, `[GDP per Capita (USD)]`, `[Sales Amount]`, `[Sales per 1M Population]`, `[Market Penetration Index]` (diverging background) | Flags via Image URL |
| Decomposition tree | Analyze `[Sales Amount]`; Explain by `Country[Market]`, `Country[Country]`, `Product[Category]`, `Employee[Employee Name]`, `Shipper[Shipper]` | AI splits |
| Card | "Population & GDP: World Bank (CC BY 4.0), latest year ≤ " & `[Indicator Year Used]` | Data attribution |

✅ **Checkpoint:** Europe 774,574.56 · North America 295,780.90 · Latin America 195,437.58.

> If the Azure Maps visual isn't available (tenant setting or Desktop option), use a **Filled map** or a bubble **Map**.
> Check the Desktop setting under *Options → Security → Map and filled map visuals*.

---

## 7. Sales Team

**Questions:** Who is on target? How does each manager's team perform?

| Visual | Fields / settings | Advanced feature |
|---|---|---|
| Matrix | Rows `Employee[Level 1]` › `[Level 2]` › `[Level 3]`; Values `[Sales (Org Hierarchy)]`, `[Target Amount]`, `[Target Attainment %]` (font colour fx `[Color Attainment]`) | **Parent-child hierarchy** (`PATH`), ragged-hierarchy handling |
| Table | `[Employee Avatar SVG]`, `Employee[Employee Name]`, `[Employee Sales Rank]`, `[Sales Amount]`, `[Target Amount]`, `[Attainment Bullet SVG]`, `[Target Attainment Status]`. Image height 24–40 px | **SVG measures** (bullet chart and avatar) |
| Line and clustered column | X `Date[Year Month]`, columns `[Sales Amount]`, line `[Target Amount]` (single Y axis) | Responds to the table selection |
| Card | `[Team Members Visible]` with label "people in your view" | Makes RLS visible |

✅ **Checkpoint:** #1 Margaret Peacock 232,890.85. Attainment 2025 = 88.8 %.

---

## 8. Operations

**Questions:** Do we ship on time? Which shippers and countries cause delays?

| Visual | Fields / settings | Advanced feature |
|---|---|---|
| Card (new) ×5 | `[On-Time Ship %]`, `[Avg Days to Ship]`, `[Late Orders]`, `[Open Orders]`, `[Freight per Order]` | — |
| Column chart | X `Ship Days Bucket[Bucket]`, Y `[Orders in Ship Days Bucket]` | Dynamic segmentation (histogram) |
| Key influencers | Analyze `Sales[Ship Status]` = "Shipped Late"; Explain by `Shipper[Shipper]`, `Country[Country]`, `Employee[Employee Name]`, `Product[Category]`, `Date[Day Name]`; **Expand by** `Sales[Order ID]` | AI visual at the right grain |
| Line chart | X `Date[Year Month]`, Y `[On-Time Ship %]`; Analytics constant line 0.95 "SLA" | Analytics pane |
| Line chart | X `Date[Year Month]`, Y `[Sales Amount]`, `[Sales Amount by Ship Date]` | **Inactive relationship** (`USERELATIONSHIP`) |
| Table | `Shipper[Shipper]`, `[Orders]`, `[On-Time Ship %]`, `[Avg Days to Ship]`, `[Freight per Order]` | — |

✅ **Checkpoint:** shipped 809 · late 37 · open 21 · on-time 95.4 % · avg 8.5 days.

---

## 9. Profitability (restricted: executives only)

**Questions:** Where do we make money? How much margin do discounts give away?

| Visual | Fields / settings | Advanced feature |
|---|---|---|
| Card (new) ×4 | `[Gross Margin]`, `[Gross Margin %]`, `[Contribution Margin %]`, `[Negative Margin Lines]` | OLS-secured measures |
| Matrix (P&L) | Rows `P&L Line[Line]`, Columns `Date[Year]`, Values `[P&L Value]`, `[P&L % of Net Sales]`; font colour rule: bold-looking dark ink for `Line Type` = Subtotal (or a background band) | **Disconnected-table P&L statement** |
| Waterfall | Category `P&L Line[Line]` (visual filter Line Type = Value), Y `[P&L Value]` | P&L bridge ending in contribution margin |
| Scatter | X `[Discount %]`, Y `[Gross Margin %]`, Values `Product[Product Name]`, Size `[Sales Amount]` | Discount leakage |
| Table | `Sales[Order ID]`, `Product[Product Name]`, `[Discount %]`, `[Sales Amount]`, `[COGS]`, `[Gross Margin]`; visual filter `[Gross Margin]` < 0 | Exception list |

✅ **Checkpoint:** COGS 845,298.00 · GM 420,495.04 · GM % 33.2 % · 23 negative-margin lines.
When viewed as any non-executive role, these visuals show *field doesn't exist* (OLS working as intended).

---

## 10. Customer Detail (drillthrough, hidden)

* Page type: **Drillthrough**. Drillthrough field `Customer[Customer Name]`, *Keep all filters* on.
* Back button (top-left), title `"Customer · " & SELECTEDVALUE(Customer[Customer Name])`.
* Cards: flag (`Country[Flag URL]` in a table with one row), country, RFM segment and code, first and last order, lifetime orders and sales.
* Line chart: monthly `[Sales Amount]`. Bar chart: top products. Table: orders with ship status.

## 11. TT Month (tooltip, hidden)

* Page information → **Allow use as tooltip** ON. Canvas settings → Type **Tooltip** (320 × 240).
* Cards: `[Sales Amount]`, `[Sales PY]`, `[Sales YoY %]`. Bar chart: top 3 categories.
* Attach to monthly charts: visual → Format → Tooltips → Type *Report page* → *TT Month*.

## 12. TT Product (tooltip, hidden)

* Cards: `[Product Sales Rank]`, `[ABC Class]`, list price, stock status. Line: monthly sales sparkline.

## 13. About & Security

* Text: business context, data sources and licences, the date-shift note, synthetic-data note.
* Security panel: `[Current User]`, `[Current Employee]`, `[Visible Markets]`, `[Visible Employees]`, `[Visible Sales Rows]`.
* `[Last Refresh Label]`, a picture of the model diagram, and a link to the GitHub repo.

---

## Interactions and navigation (all pages)

| Feature | How |
|---|---|
| Page navigator | Insert → Buttons → Navigator → **Page navigator** (hidden pages are excluded automatically) |
| Filter panel | Group "Filter panel" in the Selection pane. Bookmarks *Filters – open* / *Filters – closed* with **Data unchecked** (capture visibility only) |
| Reset | Bookmark *Reset* with **Data checked** on a clean state; button "Reset filters" |
| Sync slicers | View → Sync slicers: Date, Market, Category on all analysis pages; Currency on all pages |
| Edit interactions | Executive: the narrative card ignores the small multiples; Sales Team: the table filters the line chart |
| Mobile layout | View → Mobile layout for *Executive Summary* (cards on top, trend, narrative) |
| Accessibility | Alt text on every visual (can be a measure), logical tab order (Selection pane → Tab order), no colour-only meaning |
