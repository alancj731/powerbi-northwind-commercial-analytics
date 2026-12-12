# Data model

A **star schema** with two facts at different granularities, one external macro-economic fact,
a daily FX fact, and a set of disconnected helper tables that power the interactive features.

```mermaid
erDiagram
    Date ||--o{ Sales : "Order Date (active)"
    Date ||--o{ Sales : "Ship Date (inactive)"
    Customer ||--o{ Sales : "Customer ID"
    Product ||--o{ Sales : "Product ID"
    Employee ||--o{ Sales : "Employee ID"
    Shipper ||--o{ Sales : "Shipper ID"
    Country ||--o{ Sales : "Country ISO3"
    Date ||--o{ Targets : "Month Start"
    Employee ||--o{ Targets : "Employee ID"
    Date ||--o{ FX_Rate : "Date"
    Country ||--o{ Country_Indicator : "Country ISO3"
    Product ||--|| Product_Cost : "Product ID (1:1)"
```

`Targets` has **no** relationship to `Product`. Its category grain is applied with `TREATAS`
in the measure. See [the granularity section](#the-granularity-problem-targets).

## Tables

| Table | Type | Grain / rows | Source | Notes |
|---|---|---|---|---|
| **Sales** | Fact | Order line · 2,155 | Northwind OData + costs CSV | Freight allocated to lines. Ship status and days to ship pre-computed. `Cost Amount` is OLS-secured. |
| **Targets** | Fact | Month × Employee × Category · 1,728 | `data/sales_targets.csv` | Coarser grain than Sales. |
| **FX Rate** | Fact | Day × Currency · 8,768 | Frankfurter API | Every calendar day (gaps filled per currency). USD rows have rate 1. |
| **Country Indicator** | Fact | Country × Year × Indicator · 462 | World Bank API | Long format (population, GDP). |
| **Product Cost** | Fact (1:1) | Product · 77 | `data/product_costs.csv` | Table-level OLS. |
| **Date** | Dimension | Day · 1,096 | Generated in M | 2024-01-01 → 2026-12-31. Marked as date table. Fiscal year starts July. |
| **Customer** | Dimension | Customer · 91 | Northwind + derived | RFM scores and segment, cohort month, `Market` (hidden, for RLS). |
| **Product** | Dimension | Product · 77 | Northwind | Category and supplier denormalised. |
| **Employee** | Dimension | Employee · 9 | Northwind | Self-referencing hierarchy (`PATH`). PII columns are OLS-secured. |
| **Shipper** | Dimension | Shipper · 3 | Northwind | |
| **Country** | Dimension | Country · 21 | Northwind + World Bank | ISO codes, market, income level, capital coordinates, flag URL. |
| **Currency** | Disconnected | 8 | M literal | Slicer plus the dynamic format string per currency. |
| **Security User** | Disconnected (hidden) | 9 | M literal | UPN → Employee ID for dynamic RLS. |
| **Last Refresh** | Disconnected (hidden) | 1 | M | Refresh timestamp (UTC). |
| **Time Intelligence** | Calculation group | 11 items | DAX | Current, MTD, QTD, YTD, FYTD, PY, PY YTD, YoY Change, YoY %, Rolling 3M, Rolling 12M. |
| Product Ranking Axis, Basket Product, Cohort Offset, PVM Step, P&L Line, Ship Days Bucket, Top N | Disconnected | small | DAX | Helper axes for advanced patterns. |
| Metric Selector, Dimension Selector | Field parameters | 5 each | DAX (UI) | Measure and dimension switching. |
| **_Measures** | Measure table | — | Enter data | 101 measures in 12 display folders. |

## Relationships

Turn **off** *Autodetect new relationships* before loading, then create exactly these:

| From (many side) | To (one side) | Cardinality | Cross-filter | Active |
|---|---|---|---|---|
| Sales[Order Date] | Date[Date] | *:1 | Single | ✅ |
| Sales[Ship Date] | Date[Date] | *:1 | Single | ❌ (used by `USERELATIONSHIP`) |
| Sales[Customer ID] | Customer[Customer ID] | *:1 | Single | ✅ |
| Sales[Product ID] | Product[Product ID] | *:1 | Single | ✅ |
| Sales[Employee ID] | Employee[Employee ID] | *:1 | Single | ✅ |
| Sales[Shipper ID] | Shipper[Shipper ID] | *:1 | Single | ✅ |
| Sales[Country ISO3] | Country[Country ISO3] | *:1 | Single | ✅ |
| Targets[Month Start] | Date[Date] | *:1 | Single | ✅ |
| Targets[Employee ID] | Employee[Employee ID] | *:1 | Single | ✅ |
| FX Rate[Date] | Date[Date] | *:1 | Single | ✅ |
| Country Indicator[Country ISO3] | Country[Country ISO3] | *:1 | Single | ✅ |
| Product Cost[Product ID] | Product[Product ID] | 1:1 | Both (forced for 1:1) | ✅ |

No bidirectional filters except the forced 1:1. Every filter flows from the dimension to the fact.

## Design decisions worth talking about in an interview

### Star schema, not snowflake
Country is related **directly** to Sales (`Sales[Country ISO3]`), not through Customer. That makes
Country a conformed dimension shared by two facts (Sales and Country Indicator). Customer keeps a
hidden `Market` column only because the market RLS role must also filter the customer list.

### The granularity problem (Targets)
Targets exist per **month × employee × category**. Sales exist per **day × product × customer**.
`[Target Amount]` returns a value only when the visual is at target grain or coarser:

* every product of the visible categories is visible (no product or supplier filter),
* every day of the visible months is visible (no week or day filter),
* nothing filters a dimension Targets doesn't have (customer, country, shipper).

Otherwise it returns BLANK instead of a misleading number. Category is applied with
`TREATAS(VALUES('Product'[Category ID]), Targets[Category ID])`. A physical relationship to
Product would be many-to-many and would show the category target next to single products.

### Logic pushed upstream
Static attributes are computed **once at refresh** in Power Query: ship status, days to ship, freight
allocation, RFM scores, cohort month, flag URL. DAX holds only what must react to filters. The only
DAX calculated columns are the `PATH` hierarchy helpers, because `PATH` exists only in DAX.

### Currency conversion at daily grain
All amounts are stored in USD. Every money measure converts with the rate **of the transaction
date**, so a `Sales Amount` in EUR for a quarter is the sum of daily conversions, not the quarterly
total times one average rate. Because the base measures convert, everything built on them
(margin, AOV, YoY …) converts automatically. Each money measure has a **dynamic format string**
from `'Currency'[Format String]`, so the value stays numeric and sortable.

### Order-grain metrics on a line-grain fact
Ship status repeats on every line of an order. Operational measures count `DISTINCT` orders or
iterate `VALUES(Sales[Order ID])`, so a 5-line late order counts as one late order.

## Model conventions

* Table and column names are business-friendly, with spaces. Keys end in `ID`.
* All measures live in `_Measures`, in numbered display folders (`01 Sales` … `11 Security`).
* Fact columns that only feed measures are hidden. Users drag measures, not columns.
* Every text column with a natural order has a **Sort by column**:

| Column | Sort by |
|---|---|
| Date[Month Name], Date[Month Short] | Date[Month Number] |
| Date[Year Month] | Date[Year Month Number] |
| Date[Year Quarter] | Date[Year Quarter Number] |
| Date[Day Name], Date[Day Short] | Date[Day of Week Number] |
| Date[Fiscal Year] | Date[Fiscal Year Number] |
| Customer[RFM Segment] | Customer[RFM Segment Order] |
| Currency[Currency Code] | Currency[Sort Order] |
| PVM Step[Step] | PVM Step[Step Order] |
| P&L Line[Line] | P&L Line[Line Order] |
| Ship Days Bucket[Bucket] | Ship Days Bucket[Bucket Order] |

* **Data categories:** Country[Country] → *Country/Region*, Country[Latitude]/[Longitude] → *Latitude/Longitude*,
  Country[Flag URL] and the two SVG measures → *Image URL*, Customer[City] → *City*.
* **Hierarchies:** Date *Calendar* (Year › Year Quarter › Year Month › Date), Date *Fiscal*
  (Fiscal Year › Fiscal Quarter › Year Month), Product *Category* (Category › Product Name),
  Country *Geography* (Market › Country), Employee *Org* (Level 1 › Level 2 › Level 3).
