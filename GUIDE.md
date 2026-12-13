# Build Guide: Northwind Global Commercial Analytics

This guide takes you from an empty Windows VM to a published, secured Power BI report, dashboard and app.
Every phase ends with a ✅ **checkpoint**: numbers you must see before moving on. The independent
reference values come from [`scripts/expected_values.py`](scripts/expected_values.py).

**Where things run**

| Machine | What you do there |
|---|---|
| This repo (any OS) | Edit text files and commit/push. Optional: regenerate CSVs and expected values with Python |
| **Windows VM** | Power BI Desktop, Tabular Editor, DAX Studio, and everything in Phases 1–9 |
| Browser | GitHub, Power BI service (app.powerbi.com) |

**Time budget:** about 35–45 hours in total. Phases 0–4 (data and model) take ~15 h, Phase 6 (pages) ~12 h, and the rest ~10 h.
Commit to git at the end of every phase. The diff history is part of your portfolio.

**Legend:** 📄 = file in this repo to use · ✅ = checkpoint · ⚠️ = common pitfall · 💡 = talking point for interviews

---

## Contents

- [Phase 0: Prepare GitHub, the VM and accounts](#phase-0-prepare-github-the-vm-and-accounts)
- [Phase 1: Create the Power BI project](#phase-1-create-the-power-bi-project)
- [Phase 2: Power Query](#phase-2-power-query)
- [Phase 3: Semantic model](#phase-3-semantic-model)
- [Phase 4: DAX](#phase-4-dax)
- [Phase 5: Report foundation (theme, template, navigation)](#phase-5-report-foundation)
- [Phase 6: Build the pages](#phase-6-build-the-pages)
- [Phase 7: Row-level and object-level security](#phase-7-row-level-and-object-level-security)
- [Phase 8: Performance, quality, accessibility](#phase-8-performance-quality-accessibility)
- [Phase 9: Publish: refresh, security, dashboard, app](#phase-9-publish)
- [Phase 10: Showcase it](#phase-10-showcase-it)
- [Appendix A: Incremental refresh (optional)](#appendix-a-incremental-refresh-optional)
- [Appendix B: How to talk about this project](#appendix-b-how-to-talk-about-this-project)

---

## Phase 0: Prepare GitHub, the VM and accounts

### 0.1 Put this repo on GitHub (public)

Power Query reads two small CSV files from `/data` through GitHub's raw URLs. That keeps every source a cloud
source, so the service can refresh without a gateway. The repo must therefore be **public**.

```bash
# in this folder
git add .
git commit -m "Scaffold Power BI portfolio project"
# create an EMPTY public repo on github.com first, then:
git remote add origin https://github.com/<github-user>/<repo-name>.git
git push -u origin main
```

Open `https://raw.githubusercontent.com/<github-user>/<repo-name>/main/data/product_costs.csv` in a browser.
You should see CSV text.

### 0.2 Prepare the Windows VM

- [ ] Windows 10/11 64-bit, **8 GB RAM minimum (16 GB recommended)**, 4 vCPU, internet access.
- [ ] **Power BI Desktop**. The Microsoft Store version updates itself, which is recommended. Otherwise use the 64-bit installer.
- [ ] **Git for Windows**.
- [ ] **Tabular Editor 2** (free, from the TabularEditor GitHub releases page) and **DAX Studio** (daxstudio.org).
      Both register themselves under *External tools* in Power BI Desktop.
- [ ] Optional: **VS Code** with the *Power Query / M Language* and *TMDL* extensions (syntax highlighting for this repo),
      **Python 3** (to run the scripts), and **ScreenToGif** (Phase 10).

### 0.3 Clone and test the sources from the VM

```powershell
git clone https://github.com/<github-user>/<repo-name>.git C:\dev\northwind-pbi
cd C:\dev\northwind-pbi
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\scripts\Test-PublicApis.ps1 -RepoRawBaseUrl "https://raw.githubusercontent.com/<github-user>/<repo-name>/main/data/"
```

✅ **Checkpoint:** all 7 lines are `[ OK ]`. If one fails, fix it now (proxy, URL typo, private repo). Every later phase depends on it.

### 0.4 Power BI service account and test users

- The Power BI service requires a **work or school account**. Personal addresses (Gmail, Outlook.com) can't sign up.
  If you have no suitable tenant, create one with a Microsoft 365 business trial. It gives you a `<name>.onmicrosoft.com`
  domain where you're the admin and can create test users.
- Publishing, sharing and testing RLS with real viewers needs **Power BI Pro** (or PPU), or a workspace on Fabric capacity.
  A Pro or Fabric **trial** is enough for this project. Check Microsoft's current licensing page, because trial terms change.
- Create **3–4 test users** in the tenant (Microsoft 365 admin center → Users). Recommended:

| Test user | Will be in role | Expected view |
|---|---|---|
| `exec.viewer@<tenant>` | Executive | everything |
| `steven.buchanan@<tenant>` | Sales Team | Steven + 3 reports |
| `nancy.davolio@<tenant>` | Sales Team | Nancy only |
| `eu.analyst@<tenant>` | Market Analyst - Europe | European customers only |

> 💡 You don't need real users for **Desktop** testing. *View as → Other user* accepts any text.
> Real users matter for the **service** test in Phase 9.

📄 Edit [`powerquery/04_dimensions/Security_User.pq`](powerquery/04_dimensions/Security_User.pq) and set
`Domain = "<tenant>.onmicrosoft.com"`.

---

## Phase 1: Create the Power BI project

### 1.1 Global options (File → Options and settings → Options)

| Section | Setting |
|---|---|
| Preview features | If listed, enable: **Power BI Project (.pbip) save option**, **Store semantic model using TMDL format**, **Store reports using enhanced metadata format (PBIR)**, **TMDL view**, **DAX user-defined functions**. Items that are already generally available no longer appear here. Restart Desktop. |
| Data Load | Untick **Auto date/time for new files** |
| Regional settings | Model language: English (United States) |
| Security | Tick **Use Map and Filled Map visuals** (and the Azure Maps option if shown) |

### 1.2 Current-file options (File → Options → *Current File* section)

| Section | Setting |
|---|---|
| Data Load | Untick **Autodetect new relationships after data is loaded**. Untick **Auto date/time** |
| Regional settings | Locale for import: **English (United States)** |
| Report settings | Untick **Allow users to change filter types**. Leave the rest at the defaults |

⚠️ Auto date/time creates a hidden date table for every date column. It bloats the model and conflicts with
our own `Date` table. Turn it off **before** loading data.

### 1.3 Save as a Power BI project

File → Save as → **Save as type: Power BI project files (*.pbip)** →
`C:\dev\northwind-pbi\report\NorthwindCommercialAnalytics.pbip`

✅ **Checkpoint:** `git status` shows new folders `report/NorthwindCommercialAnalytics.Report/` and
`…SemanticModel/`. There's no `cache.abf` in the list (the `.gitignore` handles it).

```powershell
git add . ; git commit -m "Phase 1: empty PBIP project"
```

---

## Phase 2: Power Query

📄 All code: [`powerquery/`](powerquery). Inventory, dependencies and expected row counts: [`powerquery/README.md`](powerquery/README.md).

Open **Home → Transform data**. For every query you create:
**New Source → Blank query → Advanced Editor → paste → rename to the exact name in the file header**.

### 2.1 Query groups

Right-click the Queries pane → **New group** (7 times): `00 Parameters`, `01 Functions`, `02 Sources`, `03 Staging`,
`04 Dimensions`, `05 Facts`, `06 Data Quality`. Move each new query into its group as you go.

### 2.2 Parameters

**Home → Manage Parameters → New**, required, with these current values:

| Name | Type | Current value |
|---|---|---|
| pNorthwindUrl | Text | `https://services.odata.org/V4/Northwind/Northwind.svc/` |
| pRepoRawBaseUrl | Text | `https://raw.githubusercontent.com/<github-user>/<repo-name>/main/data/` |
| pYearOffset | Decimal number | `28` |
| pFiscalYearStartMonth | Decimal number | `7` |
| pWorldBankStartYear | Decimal number | `2015` |
| pWorldBankEndYear | Decimal number | `2025` |
| pWorldBankPageSize | Decimal number | `500` |
| pReportingCurrencies | Text | `EUR,GBP,CAD,SEK,CHF,BRL,MXN` |
| pSecurityDomain | Text | `yourtenant.onmicrosoft.com` (keep the placeholder in git; set your tenant in the service: Settings → M Parameters, step 9.3) |

Then create **cfg_ModelDates** as a blank query (📄 `00_parameters/cfg_ModelDates.pq`).

💡 *Why 28 years?* The Gregorian calendar repeats every 28 years (between 1901 and 2099). Shifted dates keep their weekday
and 1996-02-29 becomes 2024-02-29. Read the header of `pYearOffset.pq`.

### 2.3 Functions, and a test for each

Create the four functions from `01_functions/`. Test each one in a temporary blank query, then delete the test query:

| Test formula | Expected |
|---|---|
| `= fnShiftDate(#datetimezone(1996, 7, 4, 0, 0, 0, 0, 0), 28)` | `04/07/2024` or `7/4/2024`, depending on your locale |
| `= fnGetWorldBankIndicator("SP.POP.TOTL")` | ~2,800–2,900 rows (all countries and aggregates, 2015–2025) |
| `= fnGetFxRates(#date(2024, 7, 1), #date(2024, 7, 31), "EUR,GBP")` | 46 rows (23 business days × 2) |
| `= fnGetRepoCsv("product_costs.csv")` | 77 rows, 4 columns |

Select `fnShiftDate` in the Queries pane. The documentation you wrote (`Documentation.*` metadata) appears in the function dialog.

### 2.4 Credentials and privacy levels

The first time each host is called, Power Query asks for credentials. Choose **Anonymous** and the **root URL** of the host:
`https://services.odata.org/`, `https://api.worldbank.org/`, `https://api.frankfurter.dev/`, `https://raw.githubusercontent.com/`.

Then **File → Options and settings → Data source settings** → each source → **Edit Permissions → Privacy level: Public**.

⚠️ Don't use *Ignore privacy levels* (Options → Privacy) as a shortcut. The service doesn't refresh the same way, and
privacy levels are part of what you're demonstrating.

### 2.5 Source and staging queries (load OFF)

Create `02_sources/src_Northwind` and every file in `03_staging/` in the order of the inventory table.
Right-click each → untick **Enable load** (the name turns *italic*).

✅ **Checkpoint**

| Query | Rows | Spot check |
|---|---|---|
| stg_Orders | 830 | first `Order Date` = 2024-07-04, `Order ID` 10248, Freight 32.38 |
| stg_OrderDetails | 2,155 | `Discount` values are clean (0.15, not 0.150000006) |
| stg_SalesLines | 2,155 | `Net Amount` of line 10248/11 = 168.00 |
| stg_WorldBankCountries | 217 | no "Aggregates" region. Region "Latin America & Caribbean" has no trailing space |
| stg_SalesTargets | 1,728 | first `Month Start` = 2024-07-01 |

**Query folding check:** select `stg_Orders` → right-click the `SelectedColumns` step. *View Native Query* is often
greyed out for OData. Instead use **Tools → Diagnose step** and open the generated *Diagnostics* query. The request URL
contains `$select=OrderID,CustomerID,...`, which proves the step folded.

### 2.6 Dimensions and facts (load ON)

Create the files in `04_dimensions/` and `05_facts/` (inventory order). Names with spaces: **Security User**,
**Last Refresh**, **FX Rate**, **Country Indicator**, **Product Cost**.

✅ **Checkpoint**

| Query | Rows | Spot check |
|---|---|---|
| Date | 1,096 | 2024-01-01 → 2026-12-31. 2024-07-01 has Fiscal Year **FY2025** and Fiscal Month 1 |
| Country | 21 | `Country ISO3` never null. UK → GBR, USA → USA, Venezuela → VEN. Market column has 3 values |
| Customer | 91 | 89 have `First Order Date`. 2 are "No Purchases". *QUICK-Stop* has R/F/M scores |
| Sales | 2,155 | sum of `Freight Allocated` for order 10248 = 32.38 |
| FX Rate | 8,768 | 1,096 days × 8 currencies, no null `Rate`. USD rate = 1 |
| Country Indicator | 462 | 21 countries × 11 years × 2 indicators |
| Targets / Product Cost | 1,728 / 77 | |

### 2.7 Data-quality queries (load OFF)

Create the two queries from `06_quality/`.

✅ **Checkpoint:** `dq_UnmatchedCountries` = **0 rows**. Then select `Sales` → **View** → tick **Column quality** and set the status bar to *Column profiling based on entire data set*: `Net Amount` shows **0% Empty**.
`dq_CountryFuzzySuggestions` lists, for example, *Venezuela → Venezuela, RB*. That's how you'd have discovered the mapping.

### 2.8 Document and load

1. **View → Query dependencies** → screenshot → `assets/screenshots/models/query-dependencies.png`.
2. **Close & Apply**.

```powershell
git add . ; git commit -m "Phase 2: Power Query layer (44 queries)"
```

💡 In the PBIP folder, open `…SemanticModel/definition/tables/Sales.tmdl`. Your M code is stored as readable text inside the partition.

---

## Phase 3: Semantic model

📄 Reference: [`docs/data-model.md`](docs/data-model.md)

### 3.1 Relationships

**Model view → Manage relationships**: delete anything auto-created, then create the 12 relationships in the table in
`docs/data-model.md`. Set `Sales[Ship Date] → Date[Date]` to **inactive**.

### 3.2 Date table

Select `Date` → **Table tools → Mark as date table** → column `Date`.

### 3.3 Sort, categorise, format, hide

1. **Sort by column:** all 10 pairs from the table in `docs/data-model.md`.
2. **Data category:** Country[Country] = Country/Region, Latitude/Longitude, Country[Flag URL] = **Image URL**, Customer[City] = City.
3. **Formats:** dates `yyyy-mm-dd`. Customer[Cohort Month] `mmm yyyy`. Sales[Discount] percentage.
4. **Hide** (right-click → Hide in report view):
   - every key column on the **many** side (`Sales[Customer ID]` …) and the ID columns of dimensions you don't display
   - all numeric `Sales` columns (users will use measures), but keep `Sales[Order ID]` and `Sales[Ship Status]` visible
   - `Customer[Market]` (it exists for RLS. Reports use `Country[Market]`)
   - the tables `Security User`, `Last Refresh`, `FX Rate`, `Product Cost`
5. **Hierarchies:** *Calendar*, *Fiscal*, *Category*, *Geography* (and *Org* after 3.5). See `docs/data-model.md`.

### 3.4 Measure table

**Home → Enter data** → name the table `_Measures` → keep the default column → **Load**.
(After Phase 4 adds measures, hide `Column1`. The table then moves to the top with a calculator icon.)

### 3.5 Calculated columns and tables

- 📄 [`dax/01_calculated_columns.dax`](dax/01_calculated_columns.dax): 5 columns on `Employee`
  (Table tools → New column). Then build the hierarchy **Org** = Level 1 › Level 2 › Level 3.
- 📄 [`dax/02_calculated_tables.dax`](dax/02_calculated_tables.dax): 6 tables (Modeling → New table) and the
  **Top N** numeric-range parameter (Modeling → New parameter → Numeric range: 3–20, step 1, default 10).
- Sort by column: `PVM Step[Step]`, `P&L Line[Line]`, `Ship Days Bucket[Bucket]` by their order columns.

✅ **Checkpoint:** `Employee[Manager Path]` of Anne Dodsworth = `2|5|9`. Her `Level 1/2/3` = Andrew Fuller / Steven Buchanan / Anne Dodsworth.
Andrew Fuller's levels are all *Andrew Fuller*.

### 3.6 Diagram layouts

In Model view, add layouts (the **+** tab at the bottom): *Sales star* (Sales + its dimensions), *Targets & FX*,
*Helpers & security*. Screenshot *Sales star* → `assets/screenshots/models/model.png`.

✅ **Checkpoint:** DAX query view → paste [`dax/14_validation_queries.dax`](dax/14_validation_queries.dax) → **select
only section 1** (row counts) → Run. Sales 2,155 · Customer 91 · Date 1,096 · Targets 1,728 · FX Rate 8,768.

```powershell
git add . ; git commit -m "Phase 3: star schema, date table, hierarchy columns"
```

---

## Phase 4: DAX

📄 [`dax/`](dax). Files are numbered in build order. Each `03`–`13` file is a **DAX query view script**:

1. **DAX query view** (left rail) → new tab → paste the whole file → **Run**.
2. Compare the result grid with the expected values in the comment above `EVALUATE`.
3. Click **Update model with changes**. Every `DEFINE MEASURE` is created in `_Measures`.

⚠️ If *Update model* doesn't appear, the measure table `_Measures` doesn't exist or is misspelled.

### 4.1 Core measures: 📄 `03_measures_core.dax`

✅ Sales 2024 / 2025 / 2026 = **208,083.97 / 617,085.20 / 440,623.87**. Orders 152 / 408 / 270.

💡 Talking point: *currency conversion at the daily rate of each transaction*. The conversion is in the base
measures, so every derived measure (margin, AOV, YoY) converts automatically.

### 4.2 Calculation group: 📄 `04_calculation_group_time_intelligence.dax`

1. **Create the group.** Model view → Data pane → **Model** tab → **⋯** on *Calculation groups (0)* → **New calculation
   group** (or Home → **Calculation group**). Answer **Yes** to *Discourage implicit measures*.
   Power BI adds a table `Calculation group` with a column `Name` and one item `Calculation item`.
2. **Rename** (Data pane → Model → *Calculation groups* → click the object → **Properties** pane → *Name*):

   | Object (icon in the tree) | Default | Rename to |
   |---|---|---|
   | Column (first child of the group) | `Name` | `Period` |
   | Table (the group itself) | `Calculation group` | `Time Intelligence` |

   Rename the column first. Then select the table and set **Precedence** `10` (Properties pane). The names must match
   exactly: the measures in step 6 filter `'Time Intelligence'[Period]`.
3. **First item:** click *Calculation item* and replace its formula in the formula bar with `Current = SELECTEDMEASURE ()`.
4. **Other 10 items:** **⋯** on *Calculation items* → **New calculation item**. In the formula bar type the item name,
   `=`, then paste that item's expression from the file, e.g.

   ```dax
   MTD =
   VAR _LastSale = CALCULATE ( MAX ( Sales[Order Date] ), REMOVEFILTERS () )
   RETURN
       IF ( MIN ( 'Date'[Date] ) <= _LastSale, CALCULATE ( SELECTEDMEASURE (), DATESMTD ( 'Date'[Date] ) ) )
   ```

   Order (= sort order in visuals; drag in the tree to fix): Current, MTD, QTD, YTD, FYTD, PY, PY YTD, YoY Change,
   YoY %, Rolling 3M, Rolling 12M. Item names are referenced by the measures too (`"PY"`, `"YoY %"` …): type them exactly.
5. **YoY %:** select the item → Properties → turn on **Dynamic format string** → `"+0.0%;-0.0%;0.0%"`.
6. **Measures:** DAX query view → paste **only** from `DEFINE` to the end of the file (the items above it are not a
   query: pasting them gives *"The syntax for 'VAR' is incorrect"*) → Run → **Update model with changes** (adds
   Sales PY / YoY / YTD).

⚠️ *Cannot find table 'Time Intelligence'* in step 6 → the group doesn't exist or is misnamed. Check the Model tab: it must
read **Time Intelligence → Period → Calculation items (11)**.

⚠️ Creating the calculation group switches on *Discourage implicit measures*. From now on, drag measures, not columns.
This also stops the key influencers visual from analyzing a categorical column such as `Sales[Ship Status]`. §6.8
shows the measure-based setup.

💡 **Precedence** sets the order when one visual uses several calculation groups (higher = applied first). With one group
it has no effect; 10 leaves room above and below for groups added later.

✅ 2025: Sales 617,085.20, Sales PY 208,083.97. For 2026, `Sales PY` covers only 1 Jan – 6 May 2025 (like-for-like).

### 4.3 Business measures

Run each file and update the model:

| File | ✅ Expected (USD, all dates unless noted) |
|---|---|
| `05_measures_targets.dax` | Target 2024/2025/2026 = 300,470 / 694,940 / 471,480. Attainment 69.3 % / 88.8 % / 93.5 % |
| `06_measures_customers.dax` | Active 67 / 86 / 81. New 67 / 21 / 1. Top-20 % share (all dates) 60.1 % |
| `07_measures_products.dax` | #1 Côte de Blaye 141,396.73 (class A). *Rank (all)* counts 1, 2, 3 … and *ABC (all)* equals *ABC* |
| `08_measures_markets.dax` | Europe / North America / Latin America sales 774,574.56 / 295,780.90 / 195,437.58 |
| `09_measures_sales_team.dax` | Margaret Peacock 232,890.85 rank 1 … Steven Buchanan 68,792.28 rank 9 |
| `10_measures_operations.dax` | Shipped 809, late 37, open 21, on-time 95.43 %, avg 8.49 days |
| `11_measures_profitability.dax` | COGS 845,298.00, GM 420,495.04 (33.22 %), 23 negative-margin lines. The PVM check shows two equal columns |

### 4.4 Field parameters: 📄 `12_field_parameters.dax`

**Report view → Modeling → New parameter → Fields** (the button is only on the Report view ribbon). Create *Metric Selector* (5 measures) and *Dimension Selector* (5 columns) in the
listed order, with *Add slicer* ticked. Compare the generated DAX with the file.

### 4.5 UI and security helpers: 📄 `13_measures_ui_and_security.dax`

**DAX query view** → new tab → paste the whole file → **Run** → **Update model with changes** (12 measures). Needs 4.2–4.4
first: it uses `[Sales YoY %]`, measures from 05/06/10 and the `Metric Selector` table.

✅ `[Executive Narrative]` returns a sentence starting *"Sales reached $1,265,793…"*.

### 4.6 Measure properties (display folders, formats, descriptions)

**Fast path:** External tools → **Tabular Editor** → *C# Script* tab → paste
📄 [`scripts/tabular-editor/Set-MeasureProperties.csx`](scripts/tabular-editor/Set-MeasureProperties.csx) → Run → **Ctrl+S**.
The output line must say *"Not in spec: none"*.

**Manual path:** select each measure → Measure tools → Display folder / Format / Description (values are in the same script).

### 4.7 Dynamic format strings and image measures

1. Measure tools → Format → **Dynamic**, expression `SELECTEDVALUE ( 'Currency'[Format String], "$#,0" )`, for the
   headline money measures: `Sales Amount`, `Gross Amount`, `Avg Order Value`, `Freight`, `Target Amount`,
   `Target Variance`, `Sales PY`, `Sales YTD`, `COGS`, `Gross Margin`, `Contribution Margin`, `P&L Value`.
2. `Attainment Bullet SVG`, `Employee Avatar SVG` → Measure tools → **Data category: Image URL**.
3. Hide `Column1` in `_Measures`.

### 4.8 Validate the whole model: 📄 `14_validation_queries.dax`

Run the whole file. Every section must match its comment. Section 5: the EUR "implied avg rate" is about 0.9.

### 4.9 Optional: DAX user-defined function

📄 [`dax/udf/LatestIndicatorValue.dax`](dax/udf/LatestIndicatorValue.dax) refactors two 15-line measures into one function.

```powershell
git add . ; git commit -m "Phase 4: 101 measures, calculation group, field parameters"
```

---

## Phase 5: Report foundation

📄 [`docs/design-system.md`](docs/design-system.md), [`docs/report-pages.md`](docs/report-pages.md)

### 5.1 Theme and canvas

1. **View → Themes → Browse for themes** → 📄 `theme/northwind-portfolio-theme.json`.
2. Format page → Canvas settings: 16:9, 1280 × 720. **View → Gridlines + Snap to grid**.

### 5.2 Build a `_Template` page

Build the header and filter panel once, then duplicate the page.

1. **Header:** a white rectangle 1280 × 64 at (0, 0) with a bottom border `#e7e7e7`.
   - Text box (title, 18 pt Semibold) at the left.
   - Card (classic) with `[Page Subtitle]`, category label off, 10 pt `#666666`, under the title.
   - Card with `[Last Refresh Label]` at the right, 9 pt `#666666`.
   - **Insert → Buttons → Navigator → Page navigator** in the middle. It updates itself as pages are added. Hidden pages are excluded.
2. **Filter panel:** a rectangle (right side, 280 × 640) containing four slicers:
   - `Date[Date]`: style *Between* (date range)
   - `Country[Market]`: dropdown
   - `Product[Category]`: dropdown
   - `Currency[Currency Code]`: tiles, **Single select ON**
   Select all five objects → **Group** them → name the group `Filter panel` (Selection pane).
3. **Toggle:** add a *Filter* icon button in the header. Create two bookmarks (View → Bookmarks):
   - hide the group → bookmark **Filters – closed**
   - show the group → bookmark **Filters – open**
   For both bookmarks: **⋯ → untick *Data*** (so they only change visibility, never reset slicers).
   Button action → Bookmark → *Filters – open*. Add a "✕" button inside the panel → *Filters – closed*.
4. Page information → **Hide this page** (the template stays as a blueprint).

### 5.3 Create the pages

Duplicate `_Template` for each page and rename. The order is the navigation order:
`Home`, `Executive Summary`, `Sales Trends`, `Customers`, `Products & Basket`, `Markets`, `Sales Team`,
`Operations`, `Profitability`, `Customer Detail`, `TT Month`, `TT Product`, `About & Security`.
Hide `Customer Detail`, `TT Month`, `TT Product`.

### 5.4 Sync slicers

**View → Sync slicers**: sync *Date*, *Market* and *Category* on all analysis pages. Sync *Currency* on every page.
*Home* and the two tooltip pages have no filter panel (6.1, 6.10). Keep the Currency slicer on them **synced but not visible**
(untick the eye column in the Sync slicers pane), so the chosen currency still applies there.

✅ **Checkpoint:** pick EUR on one page, go to another, and the subtitle says *Amounts in EUR*. The filter button opens and closes the panel
without resetting slicers.

```powershell
git add . ; git commit -m "Phase 5: theme, page template, navigation"
```

---

## Phase 6: Build the pages

📄 **Build spec for every visual: [`docs/report-pages.md`](docs/report-pages.md).** Work page by page and check each
page's ✅ before moving on. The tips below cover the parts people usually get stuck on.

### 6.1 Home
Buttons: Insert → Buttons → Blank → Format → Action → *Page navigation* → destination. Add an icon and a hover fill.
"About" overlay: build a grouped panel, then bookmarks *About – open/closed* (Data unticked), the same way as the filter panel.
Home needs no filter panel: delete the panel group and the filter button, and keep the Currency slicer synced but not visible (5.4).
If you delete them after creating the bookmarks, update the bookmarks too (select the bookmark → ⋯ → **Update**).

### 6.2 Executive Summary
- **Field parameter × calculation group:** line chart → X `Date[Year Month]`, Y `Metric Selector`,
  Legend `Time Intelligence[Period]` → Filters on this visual → Period = *Current*, *PY*. Title → **fx** → `[Trend Chart Title]`.
- **Sales vs target:** line and clustered column chart. Format → Y axis → **Secondary y-axis OFF**, so both share one scale
  (design rule: no dual axes).
- **New card visual:** add six values in one visual. Reference labels → `[Sales YoY %]` with font colour **fx** → *Field value* → `[Color YoY]`.
- **Narrative:** classic Card with `[Executive Narrative]`, word wrap on, category label off.
  (Smart Narrative and Q&A aren't allowed once OLS exists.)

### 6.3 Sales Trends
- Calculation group matrix: columns `Time Intelligence[Period]`, values `[Sales Amount]`. Notice that *YoY %* formats as a
  percentage while the other columns stay currency. That's the dynamic format string at work.
- PVM waterfall: page filter `Date[Year Month Number]` between 202507 and 202512.
- Chart/table toggle: duplicate the line chart as a table visual, group each, and create bookmarks *Trend – chart* and *Trend – table*
  (Data unticked, *Selected visuals* only).

### 6.4 Customers
- Cohort matrix: Format → Cell elements → **Background colour** → Gradient from white to `#1757ac`. Turn off row and column subtotals.
- Pareto line: sort the axis by `[Sales Amount]` (put it in Tooltips) → Analytics → *Constant line* 0.8.
- **Drillthrough:** on *Customer Detail*, add `Customer[Customer Name]` to *Drill through* and keep *Keep all filters* on.
  Right-click a customer in any table → Drill through.

### 6.5 Products & Basket
- Top N chart: axis `Product Ranking Axis[Product Name]`, value `[Sales (Top N + Others)]`, tooltip `[Top N Sort Key]`,
  ⋯ → Sort axis → `Top N Sort Key` descending.
- Basket table: add a visual-level filter `[Basket Orders (Both)]` is greater than 0, then sort by `[Basket Lift]`.
- ✅ With *Top N* = 10, the 10 bars + *Others* = total sales.

### 6.6 Markets
- Azure Map: Location `Country[Country]` only, Size `[Sales Amount]`. Adding Latitude/Longitude as well makes the map show an
  error. Bubble colour **fx** → gradient on `[Market Penetration Index]`, diverging (min red, centre **1** grey, max blue).
- Data-year label: use a classic Card for `[Indicator Year Used]` with display units *None*. The new card visual shows 2025 as *2K*.
- Table: `Country[Flag URL]` shows a flag because of its *Image URL* data category. Set Format → Image size 24 × 16.
- Scatter play axis: `Date[Year]`.

### 6.7 Sales Team
- Matrix rows `Employee[Level 1]`, `[Level 2]`, `[Level 3]` → expand all → Andrew Fuller doesn't appear twice under himself
  (that's `[Sales (Org Hierarchy)]` at work).
- Table with SVG: Format → Image size 160 × 24 (bullet), avatars 32 × 32.

### 6.8 Operations
- **Key influencers.** First add two measures to `_Measures`:

  ```dax
  Late Order Rate =                       // 1 = late, 0 = on time, blank = not shipped yet
      DIVIDE ( COALESCE ( [Late Orders], 0 ), [Shipped Orders] )

  Required Lead Days =                    // delivery window the customer gave: 14, 28 or 42 days
      AVERAGEX (
          VALUES ( Sales[Order ID] ),
          CALCULATE ( INT ( MAX ( Sales[Required Date] ) - MAX ( Sales[Order Date] ) ) )
      )
  ```

  Format *Late Order Rate* as `0.0%` and *Required Lead Days* as a whole number.

  Then build the visual: Analyze `[Late Order Rate]`. Explain by `[Required Lead Days]`, `Employee[Employee Name]`,
  `Country[Country]`. **Expand by `Sales[Order ID]`** so it analyses orders, not lines.

  ✅ *When Required Lead Days goes down 5.54, the average of Late Order Rate increases by 0.03.* By window, the late
  rate is 17.6 % for 14 days, 3.7 % for 28 days and 0 % for 42 days.

  ⚠️ Don't analyze `Sales[Ship Status]`. Because of the calculation group (*Discourage implicit measures*), the visual
  can't analyze a categorical column and shows *"This data model only supports measures and summarized fields in
  'Analyze'"*.

  ⚠️ `COALESCE` matters. Without it, an on-time order returns blank, not 0. The visual drops blanks, so only late
  orders are left, all equal to 1, and it reports *No influencers found*.

  ⚠️ In this model only **measures** in *Explain by* produced influencers. A text column with the same information
  (a `Required Window` calculated column) found nothing. Give the visual a factor as a measure, evaluated per order.

### 6.9 Profitability
Build it normally. It will only break for restricted roles in Phase 7, which is the intended result.

### 6.10 Tooltip pages
*TT Month* shows the hovered month, `[Sales Amount]` / `[Sales PY]` / `[Sales YoY %]` and the top 3 categories (bar chart with
a visual-level **Top N** filter: Category, Top 3 by `[Sales Amount]`). *TT Product* shows the product's name, list price and
stock status, its rank and ABC class, and a monthly sales sparkline.

1. On both pages: Page information → **Allow use as tooltip** ON. Canvas settings → Type **Tooltip** (320 × 240).
2. Delete the header and filter panel copied from `_Template`: nobody navigates to a tooltip page. Keep the Currency slicer
   synced but not visible (5.4).
3. **Leave the charts enough room.** When a chart's plot area is too small, Power BI draws the chart's icon instead of the data.
   Give each chart at least ~120 px of height, use a 9 pt title, and in the new card visual turn off the outline and fill
   around each value so a value like *+209.1%* isn't cut off.
4. On *TT Product*, use `[Product Sales Rank (All Products)]` and `[ABC Class (All Products)]`. Inside a tooltip, only the
   hovered product is in the filter context, so `[Product Sales Rank]` is blank (it needs `ISINSCOPE`) and `[ABC Class]`
   always says *A*.
5. Attach the pages: select a chart → Format → General → **Tooltips** → Type **Report page** → Page.
   - *TT Month*: Executive Summary *Monthly Sales vs Target* and *Monthly Sales by market*; Sales Trends trend, MoM and
     running-total charts; Sales Team *Monthly Sales vs Target*; Customer Detail monthly line.
   - *TT Product*: the price vs volume scatter (Products & Basket) and the discount vs margin scatter (Profitability).
   - Leave out the *vs prior year* chart: its legend is the calculation group, so hovering the PY line would pass
     *Period = PY* into the tooltip. Leave out the Top N bar too: its axis is the disconnected `Product Ranking Axis` table,
     so the hovered bar doesn't filter `Product`.

✅ **Checkpoint:** hover a month from Jul 2025 onwards. The tooltip shows that month (not a range), sales, prior year, a
coloured YoY and three category bars. Months before Jul 2025 have no prior year, so those two values are blank. Hover
*Côte de Blaye* (all dates, USD): rank 1, class A, the same as the ABC table.

### 6.11 About & Security
- A text box with the business context, the data-source attribution (World Bank CC BY 4.0, ECB rates via Frankfurter,
  Northwind sample data, synthetic costs/targets), the +28-year date shift, a summary of the security model and a link to
  the repo.
- New card visuals with the security helpers from `13_measures_ui_and_security.dax`: `[Current User]`,
  `[Current Employee]`, `[Visible Sales Rows]`, `[Visible Markets]`, `[Visible Employees]`, plus `[Sales Amount]`, the number
  Phase 7 checks for each role. Turn on word wrap for the values and give each long value its own row, because the sign-in
  name and the employee list are long. Set display units to *None* for the two numbers: the new card visual shows 2,155 as *2K*.
- The model diagram: **Insert → Image** → `assets/screenshots/models/model.png`, scaling *Fit*.

✅ **Checkpoint:** as yourself, the cards show your sign-in, every market and every employee. Phase 7 uses this page to
prove each role.

### 6.12 Polish pass (every page)
- [ ] Alt text on every visual. Tab order set. Titles state measure + comparison.
- [ ] **Edit interactions** reviewed (Format → Edit interactions) where a cross-filter makes no sense.
- [ ] Optional: **View → Mobile layout** for *Executive Summary*.

✅ **Checkpoint:** click through every page in USD and in EUR. Nothing shows an error. Every ✅ value in `docs/report-pages.md` matches.

```powershell
git add . ; git commit -m "Phase 6: 13 report pages"
```

---

## Phase 7: Row-level and object-level security

📄 Design and test matrix: [`docs/security-model.md`](docs/security-model.md) ·
Script and how-to: [`dax/security/`](dax/security)

### 7.1 Apply the roles

**TMDL view** → new tab → paste 📄 [`dax/security/roles.tmdl`](dax/security/roles.tmdl) (starts with `createOrReplace`,
tab-indented) → **Preview** → **Apply**.
Modeling → **Manage roles** now lists `Executive`, `Sales Team`, `Market Analyst - Europe`, `Market Analyst - Americas`.

No TMDL view in your build? Use the Option B steps in `dax/security/README.md`
(Manage roles for RLS + Tabular Editor 2 for OLS).

### 7.2 Test every row of the matrix

**Modeling → View as**:

| Test | Select | ✅ Sales Amount (USD, all dates) |
|---|---|---|
| Steven's team | ☑ Other user `steven.buchanan@<tenant>` + ☑ Sales Team | **344,581.71**. Visible employees: Steven, Michael, Robert, Anne |
| Nancy | ☑ Other user `nancy.davolio@<tenant>` + ☑ Sales Team | **192,107.60** |
| Unmapped user | ☑ Other user `nobody@<tenant>` + ☑ Sales Team | blank (fails closed) |
| Europe analyst | ☑ Market Analyst - Europe | **774,574.56**. Target blank. Customer slicer lists only European customers |
| Americas analyst | ☑ Market Analyst - Americas | **491,218.48** |
| OLS | any non-executive role | Profitability page: *"field doesn't exist"* errors. `Product Cost` and `Employee[Birth Date]` are gone from the Data pane |

Screenshot the *About & Security* page for each test → `assets/screenshots/security/rls-*.png` (for example
`rls-steven.png`). That's your evidence.

💡 Talking points: *fails closed*, *hierarchical RLS with PATH*, *secure dimensions not just facts*, *measures inherit OLS*,
*one user one role*.

```powershell
git add . ; git commit -m "Phase 7: RLS (static + dynamic hierarchical) and OLS"
```
The diff shows the new `definition/roles/*.tmdl` files. Security is now code-reviewable.

---

## Phase 8: Performance, quality, accessibility

1. **Performance Analyzer** (Optimize → Performance analyzer → Start recording → *Refresh visuals*) on every page.
   Anything over ~500 ms: copy the query into DAX Studio.
   Likely candidates are the basket table, *Top N + Others*, and the cohort matrix. All should still be fast at this data size.
2. **DAX Studio** (External tools): **Advanced → View Metrics** (VertiPaq Analyzer) to see model size per column.
   Screenshot it. With *Server Timings* on, run the slowest visual's query and note the storage-engine/formula-engine split.
3. **Best Practice Analyzer** (Tabular Editor → Tools → Best Practice Analyzer). Load Microsoft's public BPA rule set
   (the *Analysis-Services* GitHub repo, `BestPracticeRules`). Fix the issues, or document why one is intentional
   (e.g. the forced bidirectional 1:1 relationship).
4. **Accessibility:** go through the checklist in `docs/design-system.md`. Navigate a page with keyboard only.
5. **Data sanity:** rerun 📄 `dax/14_validation_queries.dax`.

```powershell
git add . ; git commit -m "Phase 8: performance and best-practice fixes"
```

---

## Phase 9: Publish

### 9.1 Workspace and publish
1. app.powerbi.com → **Workspaces → New workspace** `Northwind Commercial Analytics` (Pro, PPU or Fabric trial).
2. Desktop → **Home → Publish** → choose the workspace.

### 9.2 Credentials and refresh
Workspace → semantic model → **Settings**:
1. **Data source credentials** → for each of the 4 web sources → *Edit credentials* → **Anonymous**, privacy **Public**,
   ☑ **Skip test connection**. (The base URL alone can return an error even though the real requests work.
   Example: the GitHub source fails with *"Web.Contents failed to get contents from '…/data/' (404): Not Found"*,
   because raw.githubusercontent.com doesn't serve folders. The CSV files in that folder load fine.)
2. **Refresh now**, then check that the refresh history shows *Completed*.
3. **Scheduled refresh**: daily, your time zone, failure notifications on.
4. **Q&A**: off (not supported with OLS).

⚠️ If you get *"dataset includes a dynamic data source"*, some `Web.Contents` call builds its URL by concatenation. Every
function in this repo uses a static base URL plus `RelativePath`/`Query` to avoid it.

### 9.3 Role membership
First point dynamic RLS at your tenant: semantic model → **Settings → Data access → M Parameters** → `pSecurityDomain` =
`<tenant>.onmicrosoft.com` → **Apply** → **Refresh now**. (The repo keeps the placeholder, so your tenant name never lands in git.)

Semantic model → **⋯ → Security**:
- `Executive`: exec.viewer · `Sales Team`: steven.buchanan, nancy.davolio · `Market Analyst - Europe`: eu.analyst
- In production, assign **Entra ID security groups** rather than individuals.

Then **⋯ → Test as role** for each role. For *Sales Team* use **Now viewing as → a specific person**. Compare with the Phase 7 numbers.

### 9.4 Workspace access
Add the test users as **Viewer**. ⚠️ Admin, Member and Contributor bypass RLS and OLS. Your own account always sees everything.

### 9.5 Dashboard
1. Open the report → *Executive Summary* → hover a visual → **📌 Pin** → *New dashboard* `Northwind Executive Dashboard`.
   Pin the KPI cards, the sales-vs-target chart, the market map and the on-time trend.
2. Optional: **⋯ → Pin to a dashboard (live page)** for the Executive Summary page.
3. Dashboard → Edit → **Mobile layout**. Tile details: titles, subtitles, custom links to the report pages.
4. Dashboard settings → turn **off** the Q&A search box.
5. ✅ Sign in as `steven.buchanan` (InPrivate window). The dashboard tiles show **his team's numbers**. Dashboards respect RLS.

### 9.6 App with audiences
Workspace → **Create app**:
1. Content: the report + the dashboard. Navigation: dashboard first.
2. **Audiences:** *Leadership* (all pages; exec.viewer) and *Sales & Markets* (hide **Profitability**;
   steven.buchanan, nancy.davolio, eu.analyst).
3. Publish → share the app link.

✅ **Checkpoint:** as `eu.analyst`, the app has no Profitability page, shows only European customers, and has no broken visuals.

### 9.7 Finishing touches (optional)
- Semantic model → **Endorsement: Promoted**. Add a description to the report and semantic model.
- **Deployment pipelines** (Dev → Test → Prod) or **workspace Git integration** if your capacity supports them.
  Both are good portfolio extras.

---

## Phase 10: Showcase it

1. **Screenshots** of every page (1280 × 720) → `assets/screenshots/report/NN-page.png`, numbered in page order from
   `01-home.png` to `13-about-security.png` (at least `02-executive.png`, `04-customers.png`, `06-markets.png`).
   In `README.md`, show the Executive Summary full width and the other pages in a collapsible *More pages* section.
   Side-by-side images are too small to read.
2. **GIF** (ScreenToGif): field-parameter switching, the currency switch, drillthrough, and the RLS *View as* comparison.
3. **Export → PDF** of the report for people without a Power BI license.
4. ⚠️ **Don't use *Publish to web***. It makes the report public and anonymous, and it would expose the content your
   security model hides. Share screenshots, the GIF, the PDF and this repo instead.
5. Update `README.md`: your name, links, and anything you added or changed.
6. Commit and push. Pin the repo on your GitHub profile.

```powershell
git add . ; git commit -m "Phase 10: screenshots and README" ; git push
```

---

## Appendix A: Incremental refresh (optional)

Northwind is tiny, so this only demonstrates the technique.

1. Create two **DateTime** parameters named exactly `RangeStart` (`1/1/2024 12:00:00 AM`) and `RangeEnd`
   (`1/1/2027 12:00:00 AM`). Desktop loads everything between them, so keep them covering all data.
2. In `stg_Orders`, add this step right after `SelectedColumns`. It filters on the **original** Northwind date so the
   filter folds into the OData `$filter`, and then update the next step to reference it:
   ```m
   FilteredForIncrementalRefresh = Table.SelectRows(
       SelectedColumns,
       each [OrderDate] >= DateTime.AddZone(Date.AddYears(RangeStart, -pYearOffset), 0)
        and [OrderDate] <  DateTime.AddZone(Date.AddYears(RangeEnd, -pYearOffset), 0)
   ),
   ShiftedDates = Table.TransformColumns(FilteredForIncrementalRefresh, ...
   ```
3. Model view → `Sales` → **Incremental refresh**: archive 3 years, incrementally refresh 1 month, *only refresh complete days*.
4. Publish. The service creates partitions. The order-to-lines merge doesn't fold, so the dialog will warn. Explain
   that trade-off in your README.

⚠️ `Customer` (RFM) also reads the orders and isn't incrementally refreshed. It evaluates with the parameters'
current values, which is why `RangeStart`/`RangeEnd` must cover the full range.

---

## Appendix B: How to talk about this project

| Topic | One-liner |
|---|---|
| Data acquisition | "Four public APIs, paginated with `List.Generate`, error-handled, and written so they refresh in the service without a gateway." |
| Data quality | "A data-quality query asserts zero unmatched countries. Fuzzy matching was used to *find* mismatches, but the production join is deterministic." |
| Modelling | "A star schema with two facts at different grains. Targets use a `TREATAS` virtual relationship and blank themselves below target grain instead of showing misleading numbers." |
| DAX | "One calculation group gives 101 measures × 11 time calculations, like-for-like against the last sale date. I also used window functions, cohort retention, market basket lift and a price-volume-mix bridge." |
| Currency | "Every money measure converts at the daily rate of the transaction date, and dynamic format strings keep the values numeric." |
| Security | "Dynamic hierarchical RLS with `PATHCONTAINS`, which fails closed. Static market roles secure the dimensions as well as the facts. OLS hides costs and personal data, and measures inherit it. App audiences hide the page restricted users can't use." |
| Engineering | "Saved as PBIP with TMDL and PBIR in git, so every measure, query and role change is a reviewable diff, validated against an independent Python calculation." |
