# Power Query layer

46 queries in 7 groups. Each `.pq` file holds **one query**. The header comment says the exact query
name, the group and whether to load it. File names use `_` where the query name has a space
(`Security_User.pq` → query **Security User**).

## How to create a query from a file

1. Power Query Editor → **New Source → Blank query**.
2. **Advanced Editor** → select all → paste the file content → Done.
3. **Rename** the query to the exact name in the header. Other queries reference it by name.
4. Drag it into its group. For staging queries: right-click → untick **Enable load**.

Parameters are easiest to create with **Manage Parameters → New** (name, type, current value). The
`.pq` files show the equivalent M.

## Layers

```mermaid
flowchart LR
    P[00 Parameters] --> F[01 Functions]
    P --> S
    F --> S[02 Sources / 03 Staging<br/>load OFF]
    S --> D[04 Dimensions<br/>load ON]
    S --> X[05 Facts<br/>load ON]
    D --> X
    D --> Q[06 Data Quality<br/>load OFF]
    X --> Q
```

| Layer | Rule |
|---|---|
| Parameters | Every environment-specific value (URLs, offsets, years, currencies). No hard-coded URLs anywhere else. |
| Functions | Reusable, documented, no knowledge of the model. |
| Sources/Staging | One query per source entity. Select columns first (folding), rename to business names, set types. **Not loaded.** |
| Dimensions/Facts | Business logic and merges. Only these are loaded. They *reference* staging queries and never call a source directly (this avoids `Formula.Firewall`). |
| Data Quality | Checks that must return 0 rows or 0 orphans. **Not loaded.** |

## Inventory (create in this order)

| # | Query | Group | Load | Depends on | Expected rows |
|---|---|---|---|---|---|
| 1 | pNorthwindUrl, pRepoRawBaseUrl, pYearOffset, pFiscalYearStartMonth, pWorldBankStartYear, pWorldBankEndYear, pWorldBankPageSize, pReportingCurrencies | 00 Parameters | – | – | – |
| 2 | cfg_ModelDates | 00 Parameters | off | pYearOffset | record |
| 3 | fnShiftDate | 01 Functions | – | – | – |
| 4 | fnGetWorldBankIndicator | 01 Functions | – | WB parameters | – |
| 5 | fnGetFxRates | 01 Functions | – | – | – |
| 6 | fnGetRepoCsv | 01 Functions | – | pRepoRawBaseUrl | – |
| 7 | src_Northwind | 02 Sources | off | pNorthwindUrl | nav table |
| 8 | stg_Orders | 03 Staging | off | src_Northwind, fnShiftDate | 830 |
| 9 | stg_OrderDetails | 03 Staging | off | src_Northwind | 2,155 |
| 10 | stg_SalesLines | 03 Staging | off | stg_OrderDetails, stg_Orders | 2,155 |
| 11 | stg_Customers | 03 Staging | off | src_Northwind | 91 |
| 12 | stg_Products | 03 Staging | off | src_Northwind | 77 |
| 13 | stg_Categories | 03 Staging | off | src_Northwind | 8 |
| 14 | stg_Suppliers | 03 Staging | off | src_Northwind | 29 |
| 15 | stg_Employees | 03 Staging | off | src_Northwind, fnShiftDate | 9 |
| 16 | stg_Shippers | 03 Staging | off | src_Northwind | 3 |
| 17 | stg_ProductCosts | 03 Staging | off | fnGetRepoCsv | 77 |
| 18 | stg_SalesTargets | 03 Staging | off | fnGetRepoCsv, fnShiftDate | 1,728 |
| 19 | stg_WorldBankCountries | 03 Staging | off | – | 217 |
| 20 | stg_WorldBankIndicators | 03 Staging | off | fnGetWorldBankIndicator | ~5,500 (all countries + aggregates) |
| 21 | stg_FxRates | 03 Staging | off | fnGetFxRates, cfg_ModelDates | ~5,200 (business days × 7) |
| 22 | Date | 04 Dimensions | **on** | cfg_ModelDates | 1,096 |
| 23 | Country | 04 Dimensions | **on** | stg_Customers, stg_WorldBankCountries | 21 |
| 24 | Customer | 04 Dimensions | **on** | stg_Customers, Country, stg_SalesLines | 91 |
| 25 | Product | 04 Dimensions | **on** | stg_Products, stg_Categories, stg_Suppliers | 77 |
| 26 | Employee | 04 Dimensions | **on** | stg_Employees | 9 |
| 27 | Shipper | 04 Dimensions | **on** | stg_Shippers | 3 |
| 28 | Currency | 04 Dimensions | **on** | – | 8 |
| 29 | Security User | 04 Dimensions | **on** | – | 9 |
| 30 | Last Refresh | 04 Dimensions | **on** | – | 1 |
| 31 | Sales | 05 Facts | **on** | stg_SalesLines, stg_ProductCosts, Customer | 2,155 |
| 32 | Targets | 05 Facts | **on** | stg_SalesTargets | 1,728 |
| 33 | FX Rate | 05 Facts | **on** | stg_FxRates, cfg_ModelDates | 8,768 |
| 34 | Country Indicator | 05 Facts | **on** | stg_WorldBankIndicators, Country | 462 |
| 35 | Product Cost | 05 Facts | **on** | stg_ProductCosts | 77 |
| 36 | dq_UnmatchedCountries | 06 Data Quality | off | Country | **0** |
| 37 | dq_OrphanKeys | 06 Data Quality | off | facts + dimensions | 7 checks, all **0** |
| 38 | dq_CountryFuzzySuggestions | 06 Data Quality | off | stg_Customers, stg_WorldBankCountries | a few candidates |
| 39 | dq_SalesProfile | 06 Data Quality | off | Sales | 21 (one per column) |

## Techniques index (for your portfolio write-up)

| Technique | Where |
|---|---|
| Custom functions with documentation metadata (`Value.ReplaceType`) | `fnShiftDate` |
| REST pagination with `List.Generate` | `fnGetWorldBankIndicator` |
| `Web.Contents` + `RelativePath`/`Query` (refreshable in the service) | all `fn*` functions |
| HTTP error handling (`ManualStatusHandling`, `Value.Metadata`, `Error.Record`) | `fnGetWorldBankIndicator` |
| JSON record-of-records → table (`Record.ToTable`, `ExpandRecordColumn`, unpivot) | `fnGetFxRates` |
| Query folding to OData (`$select`) | every `stg_*` Northwind query |
| Time-zone-safe date handling | `fnShiftDate` |
| Culture-aware type conversion | `stg_ProductCosts`, `stg_SalesTargets`, `stg_WorldBankCountries` |
| Nested-table transformations in `Table.Group` (line numbers, freight allocation) | `Sales` |
| Gap filling per group (`FillDown`/`FillUp` inside `Table.Group`) | `FX Rate` |
| Calendar generated in one pass with a record column, ISO week, fiscal year | `Date` |
| Self-merge (employee → manager) | `Employee` |
| `Table.AddRankColumn` quintiles for RFM | `Customer` |
| Fuzzy matching as a discovery tool | `dq_CountryFuzzySuggestions` |
| Anti-joins for referential integrity, `Table.Profile` | `dq_OrphanKeys`, `dq_SalesProfile` |
| Formula-firewall-safe layering | staging vs. model queries |
