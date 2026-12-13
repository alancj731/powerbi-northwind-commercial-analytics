# Troubleshooting

## Power Query

| Symptom | Cause | Fix |
|---|---|---|
| `Formula.Firewall: Query 'X' (step 'Y') references other queries or steps, so it may not directly access a data source` | A query both calls a web source **and** references another query | Put the web call in its own staging query and only *reference* it (that's why `stg_WorldBankIndicators` and `stg_FxRates` exist). Set every source's privacy level to **Public** (File → Options → Data source settings → Edit permissions). |
| Dates are one day early | `Date.From` on a `datetimezone` converts to the VM's local time zone | Use `fnShiftDate` everywhere. It calls `DateTimeZone.RemoveZone` first. |
| Costs ×100, or CSV numbers fail to parse | VM locale uses a decimal comma | Keep the `"en-US"` culture argument in `Table.TransformColumnTypes` (stg_ProductCosts, stg_SalesTargets). |
| `DataSource.Error: Web.Contents failed ... 404` on the CSVs | `pRepoRawBaseUrl` wrong, branch isn't `main`, or the repo is private | Open the raw URL in a browser. It must show the CSV text. raw.githubusercontent.com is cached for a few minutes after a push. |
| World Bank query is slow or times out | The API sometimes needs 30-80 s for an uncached request (the next identical call is fast) | The functions set `Timeout = #duration(0, 0, 5, 0)`. If a refresh still fails, retry it: the second run hits the API's cache. |
| World Bank function returns 0 rows | Indicator code typo, or the year range has no data | `fnGetWorldBankIndicator` raises `WorldBank.ApiError` with the API message for bad codes. Check `pWorldBankStartYear`/`EndYear`. |
| FX Rate has nulls | A currency in `pReportingCurrencies` isn't published by the ECB | Use only codes that Frankfurter lists (`https://api.frankfurter.dev/v1/currencies`). |
| Refresh fails when Frankfurter is down | No fallback | Optional resilience: in `stg_FxRates` wrap the call: `try fnGetFxRates(...) otherwise #table(type table [Date = date, #"Currency Code" = text, Rate = number], {})`. Non-USD currencies are then blank until the next refresh. |
| Query Diagnostics show many repeated calls | Power Query evaluates each loaded query separately and re-reads shared upstream queries | Expected at this size. For big sources, stage into a Dataflow Gen2 / Lakehouse first. |

## Model and DAX

| Symptom | Cause | Fix |
|---|---|---|
| Can't drag a numeric column into a visual any more | Creating a calculation group switches on *Discourage implicit measures* | By design. Create an explicit measure. |
| `WINDOW`/`OFFSET` measures blank or error | Month not on the axis, or the axis uses another column | They need `Date[Year Month]` on the visual. The relation includes its sort column `Year Month Number`. |
| Target shows BLANK | You're below target grain (product, day, customer, country or shipper filter) | Intended. See [data-model.md](data-model.md#the-granularity-problem-targets). |
| FYTD wrong | `DATESYTD(…, "6/30")` is parsed with the model locale | Use `"30/6"` in a day-first locale model. |
| SVG measures show the URL text | Data category not set | Measure tools → Data category → **Image URL**; table → Format → Image size. |
| SVG renders blank | A raw `#` in a colour breaks the data URI | Encode as `%23` (already done in the measures). |
| DAX query view has no "Update model with changes" | The DEFINE block uses `MEASURE Table[Name]` for a table that doesn't exist | Create `_Measures` first (Phase 3). |
| `LOOKUPVALUE` error "A table of multiple values was supplied" in RLS | A UPN appears twice in `Security User` | The query de-duplicates. Check for upper/lower-case duplicates in your source. |

## Visuals

| Symptom | Fix |
|---|---|
| Azure Maps visual missing or grey | Desktop: File → Options → Security → enable map visuals. Service: tenant admin setting for Azure Maps. Fallback: Filled map. |
| Key influencers says "not enough data" | Set **Expand by** = `Sales[Order ID]`. Analyze at order grain. |
| Field-parameter visual shows the wrong title | Bind the title to `[Trend Chart Title]` (fx button next to Title text). |
| Waterfall total ≠ current-year sales | The PVM page needs a period whose prior year has data (Jul 2025 – Dec 2025 vs Jul 2024 – Dec 2024). |

## Security

| Symptom | Cause | Fix |
|---|---|---|
| A tester sees everything | They're Admin/Member/Contributor in the workspace | Make them **Viewer**, or share through the app. |
| A tester sees nothing | Not in any role, or their UPN isn't in `Security User` (Sales Team) | Add them to a role in the service. Check `[Current User]` on the About page. Guest users have UPNs like `name_domain#EXT#@tenant`. |
| "The user belongs to multiple roles that have row-level and object-level security" error | One user in two roles where one has RLS and another has OLS | One user, one role. Each role here carries its own complete OLS block. |
| Visuals say "field doesn't exist" for some users | OLS working as intended | Keep secured measures on the Profitability page and hide it with app audiences. |
| TMDL script fails to apply | Spaces instead of tabs, or `//` comments pasted | Paste `roles.tmdl` exactly, starting with `createOrReplace`. |

## Service

| Symptom | Fix |
|---|---|
| Credentials page: "Failed to update data source credentials" for Web sources | Choose **Anonymous**, privacy **Public**, and tick **Skip test connection**. The base URL alone (e.g. `https://api.worldbank.org/v2/`) can return an error, even though the full requests work. The GitHub source always fails the test with `(404): Not Found` on `…/data/`, because raw.githubusercontent.com doesn't serve folders. |
| Refresh stays *In progress* far longer than the 1–3 minutes it takes in Desktop | Check that **Enable load** is off for `src_Northwind`, `cfg_ModelDates`, every `stg_*` and both `dq_*` queries (Phases 2.5 and 2.7). The service evaluates every loaded table separately, so each extra table repeats its OData and World Bank calls. Turn load off in Desktop, then publish again. |
| "You can't schedule refresh because the dataset includes a dynamic data source" | A URL was built by string concatenation. Always pass a static base URL plus `RelativePath`/`Query` to `Web.Contents`. |
| Dashboard Q&A box errors | Q&A isn't supported on models with OLS. Turn off Q&A in the semantic model settings and hide the Q&A box on the dashboard. |
