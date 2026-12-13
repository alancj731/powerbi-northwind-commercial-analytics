# Northwind Traders · Global Commercial Analytics

**A multi-page Power BI portfolio report.** It combines live public APIs with advanced Power Query,
a production-style semantic model, advanced DAX, interactive visuals, and row- and object-level
security. It's published to the Power BI service as a secured report, dashboard and app.

> Build it yourself with **[GUIDE.md](GUIDE.md)**, which goes phase by phase with a checkpoint after every step.

![Executive Summary](assets/screenshots/report/02-executive.png)

<details>
<summary><b>More pages</b> (click to expand)</summary>

**Sales Trends**

![Sales Trends](assets/screenshots/report/03-sales-trends.png)

**Customers**

![Customers](assets/screenshots/report/04-customers.png)

**Products & Basket**

![Products & Basket](assets/screenshots/report/05-products-basket.png)

**Markets**

![Markets](assets/screenshots/report/06-markets.png)

**Sales Team**

![Sales Team](assets/screenshots/report/07-sales-team.png)

**Operations**

![Operations](assets/screenshots/report/08-operations.png)

**Profitability**

![Profitability](assets/screenshots/report/09-profitability.png)

**Customer Detail (drillthrough)**

![Customer Detail (drillthrough)](assets/screenshots/report/10-customer-detail.png)

**About & Security**

![About & Security](assets/screenshots/report/13-about-security.png)

**Executive dashboard (Power BI service)**: pinned tiles; they respect row-level security

![Northwind Executive Dashboard](assets/screenshots/dashboard/dashboard.png)

</details>


---

## The business story

*Northwind Traders* is a specialty-food distributor selling to 89 customers in 21 countries through
9 sales employees. Leadership wants one report that answers:

1. **Performance:** Are we growing like-for-like versus last year, and are we on target?
2. **Customers:** Are we acquiring *and* retaining customers? How concentrated is revenue?
3. **Products:** Which products matter (ABC), and what do customers buy together?
4. **Markets:** Where are we under-penetrated relative to the size of each economy?
5. **People:** Which managers and reps are on target?
6. **Operations:** Do we ship on time, and what drives late shipments?
7. **Profitability** *(executives only)*: Where do discounts give margin away?

## Report at a glance

| # | Page | Highlights |
|---|---|---|
| 1 | **Home** | Navigation tiles, KPI strip, "About" overlay (bookmarks) |
| 2 | **Executive Summary** | New card visual with YoY reference labels, *field parameter × calculation group* trend, sales vs target, small multiples, DAX-generated narrative |
| 3 | **Sales Trends** | Time-intelligence calculation group matrix, `WINDOW` moving average and running total, `OFFSET` MoM, **price-volume-mix waterfall**, calendar heat map, ribbon chart |
| 4 | **Customers** | New vs returning, **cohort retention heat map**, RFM segmentation, Pareto (80/20), drillthrough to customer detail |
| 5 | **Products & Basket** | **Top N + Others** (what-if parameter), dynamic ABC classification, **market-basket analysis** (confidence and lift) |
| 6 | **Markets** | Azure Map coloured by a *market penetration index* (sales share ÷ GDP share, World Bank data), GDP vs sales scatter with play axis, flags, decomposition tree |
| 7 | **Sales Team** | Ragged **parent-child hierarchy** (`PATH`), **SVG bullet charts and avatars** inside a table, `RANK` vs `RANKX` |
| 8 | **Operations** | Days-to-ship histogram (dynamic segmentation), **key influencers** on the late-order rate (measure-based, because the calculation group blocks categorical targets), inactive-relationship measure (`USERELATIONSHIP`) |
| 9 | **Profitability** 🔒 | P&L statement and waterfall built from a disconnected table, discount-leakage scatter. Hidden by **OLS** for non-executives |
| 10–13 | Customer Detail · TT Month · TT Product · About & Security | Drillthrough, report-page tooltips, live "who am I / what can I see" security panel |

Page-by-page build spec: [docs/report-pages.md](docs/report-pages.md)

## Architecture

```mermaid
flowchart LR
    subgraph Sources["Public sources (no keys, all cloud → no gateway)"]
        NW["Northwind OData v4<br/>orders, customers, products, employees"]
        WB["World Bank API<br/>population, GDP, country metadata"]
        FX["Frankfurter API<br/>ECB daily FX rates"]
        GH["GitHub raw CSV<br/>synthetic costs and targets"]
    end
    subgraph PQ["Power Query (44 queries)"]
        P["Parameters and functions"] --> S["Staging (not loaded)"] --> M["Dimensions and facts"]
        M --> DQ["Data-quality checks"]
    end
    subgraph Model["Semantic model"]
        STAR["Star schema<br/>2 facts at different grain"]
        DAX["101 measures · calc group<br/>field parameters"]
        SEC["RLS (static + dynamic hierarchical)<br/>OLS (tables + columns)"]
    end
    subgraph Service["Power BI service"]
        R["Report (13 pages)"] --> D["Dashboard"]
        R --> A["App with audiences"]
        REF["Scheduled refresh"]
    end
    NW & WB & FX & GH --> PQ --> Model --> Service
```

## Data sources

| Source | Endpoint | Used for | Auth |
|---|---|---|---|
| Northwind (OData v4) | `services.odata.org/V4/Northwind/Northwind.svc` | Orders, lines, customers, products, employees, shippers | Anonymous |
| World Bank Indicators API | `api.worldbank.org/v2` | Population, GDP (current US$), region, income level, capital coordinates | Anonymous |
| Frankfurter (ECB reference rates) | `api.frankfurter.dev/v1` | Daily USD → EUR/GBP/CAD/SEK/CHF/BRL/MXN | Anonymous |
| This repo (`/data`) | `raw.githubusercontent.com/…/data/` | Standard costs and monthly targets (synthetic, reproducible) | Anonymous |
| flagcdn | `flagcdn.com` | Country flag images in tables | Anonymous (image URLs) |

**About the data:** Northwind is a fictional sample company. Its 1996–1998 orders are shifted by
**+28 years** (2024-07 → 2026-05). 28 years keeps weekdays and leap days aligned, and makes the
dates overlap real FX and World Bank data. Costs and targets don't exist in Northwind, so they are
**synthetic**. [scripts/generate_synthetic_data.py](scripts/generate_synthetic_data.py) generates them
deterministically (seed 42). World Bank data is licensed CC BY 4.0.

## Data model

```mermaid
erDiagram
    Date ||--o{ Sales : "order date / ship date (inactive)"
    Customer ||--o{ Sales : ""
    Product ||--o{ Sales : ""
    Employee ||--o{ Sales : ""
    Shipper ||--o{ Sales : ""
    Country ||--o{ Sales : ""
    Date ||--o{ Targets : "month"
    Employee ||--o{ Targets : ""
    Date ||--o{ FX_Rate : ""
    Country ||--o{ Country_Indicator : ""
    Product ||--|| Product_Cost : ""
```

* **Two facts at different grains:** Sales (day × product × customer) and Targets (month × category × employee).
  `[Target Amount]` uses a `TREATAS` virtual relationship and blanks itself below target grain.
* **Daily-rate currency conversion:** a currency slicer converts every money measure at the
  transaction-date rate. **Dynamic format strings** show €, £, kr … while the values stay numeric.
* **Logic pushed upstream:** freight allocation, ship status, RFM scores and cohort month are computed
  once in Power Query. DAX holds only what must react to filters.

Details and design decisions: [docs/data-model.md](docs/data-model.md)

## Power Query highlights

* **REST pagination** with `List.Generate` (World Bank), and **HTTP error handling** with `ManualStatusHandling` and `Error.Record`.
* **Refreshable web calls:** a static base URL plus `RelativePath`/`Query`, so scheduled refresh works without a gateway.
* **Custom functions with documentation metadata** (`Value.ReplaceType`).
* **Time-zone-safe dates:** fixes the classic `Date.From(datetimezone)` off-by-one bug.
* **Nested-table transformations:** per-order line numbering and freight allocation inside `Table.Group`.
* **Per-group gap filling** of FX rates across weekends and holidays.
* **Formula-firewall-safe layering** (staging vs. model queries), **query folding** to OData `$select`.
* **Data-quality queries:** a zero-row country-match check, and fuzzy matching used to *discover* name mismatches.

All 44 queries, with a techniques index: [powerquery/README.md](powerquery/README.md)

## DAX highlights

| Pattern | File |
|---|---|
| Calculation group (11 time-intelligence items, like-for-like PY, dynamic format string) | [04_calculation_group_time_intelligence.dax](dax/04_calculation_group_time_intelligence.dax) |
| Window functions `WINDOW`, `OFFSET`, `RANK` | [03](dax/03_measures_core.dax), [07](dax/07_measures_products.dax), [09](dax/09_measures_sales_team.dax) |
| Daily-rate currency conversion and dynamic format strings | [03_measures_core.dax](dax/03_measures_core.dax) |
| Budget at a different granularity with `TREATAS` and a grain guard | [05_measures_targets.dax](dax/05_measures_targets.dax) |
| New/returning customers, cohort retention, Pareto | [06_measures_customers.dax](dax/06_measures_customers.dax) |
| Dynamic ABC, Top N + Others, market-basket lift | [07_measures_products.dax](dax/07_measures_products.dax) |
| Blending yearly macro data with "latest available year" logic | [08_measures_markets.dax](dax/08_measures_markets.dax) |
| Parent-child hierarchy, SVG measures | [01](dax/01_calculated_columns.dax), [09](dax/09_measures_sales_team.dax) |
| Price-volume-mix bridge, P&L from a disconnected table | [11_measures_profitability.dax](dax/11_measures_profitability.dax) |
| Field parameters, DAX narrative, security helpers | [12](dax/12_field_parameters.dax), [13](dax/13_measures_ui_and_security.dax) |
| Optional: DAX user-defined function | [udf/LatestIndicatorValue.dax](dax/udf/LatestIndicatorValue.dax) |

Every DAX file runs in **DAX query view** and ends with an `EVALUATE` block that shows the expected
result. [14_validation_queries.dax](dax/14_validation_queries.dax) checks the whole model against
[scripts/expected_values.py](scripts/expected_values.py), an independent calculation in Python.

## Security

| Role | Row-level security | Object-level security |
|---|---|---|
| Executive | — | — |
| Sales Team | **Dynamic and hierarchical:** `USERPRINCIPALNAME()` → employee → `PATHCONTAINS` over the reporting line. Managers see their whole sub-tree | Hides `Product Cost` (table), `Sales[Cost Amount]`, employee PII columns |
| Market Analyst - Europe / Americas | **Static:** market filter on *both* Customer and Country. Targets hidden (`FALSE()`) | same |

Restricted users never see margins. All cost measures are restricted automatically by OLS, and the
*Profitability* page is hidden from their **app audience**. The whole security definition is one
TMDL script: [dax/security/roles.tmdl](dax/security/roles.tmdl).
Test matrix with expected numbers per role: [docs/security-model.md](docs/security-model.md).

## Validated numbers (USD, all dates)

| Sales | Orders | Customers | Gross margin | On-time | Steven Buchanan's team (RLS) | Europe (RLS) |
|---|---|---|---|---|---|---|
| 1,265,793.04 | 830 | 89 | 33.2 % | 95.4 % | 344,581.71 | 774,574.56 |

## Repository structure

```
├── GUIDE.md                    ← step-by-step build guide (start here)
├── README.md
├── data/                       ← synthetic CSVs read by Power Query via GitHub raw URLs
├── powerquery/                 ← 44 M queries, one file each, grouped by layer
├── dax/                        ← calculated columns/tables, 101 measures, calc group, field params
│   ├── security/roles.tmdl     ← RLS + OLS as a TMDL script
│   └── udf/                    ← optional DAX user-defined function
├── theme/                      ← report theme JSON (validated colour-blind-safe palette)
├── docs/                       ← data model, page specs, security model, design system, troubleshooting
├── scripts/                    ← data generator, expected-value checker, API test (PowerShell),
│                                  Tabular Editor script for measure properties
├── report/                     ← the Power BI project (.pbip, TMDL + PBIR) is saved here
└── assets/screenshots/         ← report/ (page PNGs), dashboard/ (service dashboard), models/ (diagrams), security/ (RLS tests)
```

## Tech stack

Power BI Desktop (PBIP / TMDL / PBIR) · Power Query M · DAX · Power BI service (workspace, scheduled refresh,
RLS/OLS, dashboard, app) · Tabular Editor 2 · DAX Studio · Git

---

*Built by **Jian Chen** · [LinkedIn](https://www.linkedin.com/in/alanchenjian/) · [GitHub repository](https://github.com/alancj731/powerbi-northwind-commercial-analytics)*
