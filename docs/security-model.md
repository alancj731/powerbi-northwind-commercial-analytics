# Security model: RLS and OLS

## Scenario

| Persona | Needs to see | Must **not** see |
|---|---|---|
| **Executive** | Everything | — |
| **Sales manager / rep** | Their own sales plus everyone who reports to them (any depth) | Other teams' sales, product costs and margins, colleagues' personal data |
| **Market analyst** (Europe or Americas) | All sales of customers in their market | Other markets' sales or customer names, targets (they're per employee, not per market), costs, personal data |

## Roles

| Role | Type | Row-level security | Object-level security |
|---|---|---|---|
| `Executive` | — | none | none |
| `Sales Team` | **Dynamic, hierarchical** | `Employee`: `PATHCONTAINS(Employee[Manager Path], <my Employee ID>)`<br>`Security User`: only my own row | `Product Cost` (table), `Sales[Cost Amount]`, `Employee[Birth Date]`, `[Home Phone]`, `[Address]` |
| `Market Analyst - Europe` | **Static** | `Customer` and `Country`: `[Market] = "Europe"`<br>`Targets`: `FALSE()`<br>`Security User`: `FALSE()` | same as above |
| `Market Analyst - Americas` | **Static** | `Customer` and `Country`: `[Market] IN {"North America","Latin America"}`<br>`Targets`: `FALSE()`<br>`Security User`: `FALSE()` | same as above |

Script: [`dax/security/roles.tmdl`](../dax/security/roles.tmdl). How to apply it: [`dax/security/README.md`](../dax/security/README.md).

### How the dynamic rule works

```
USERPRINCIPALNAME()                      steven.buchanan@yourtenant.onmicrosoft.com
   │  LOOKUPVALUE in 'Security User'
   ▼
Employee ID                              5
   │  PATHCONTAINS on every Employee row
   ▼
Employee[Manager Path] contains "5"?     2|5 ✅   2|5|6 ✅   2|5|7 ✅   2|5|9 ✅   2|1 ❌ ...
   │  relationships Employee → Sales, Employee → Targets
   ▼
Sales and Targets of employees 5, 6, 7, 9
```

* `COALESCE(…, -1)`: an unmapped user gets ID −1, which matches no path, so they see nothing. The rule fails closed.
* The `Security User` table is secured too, so a rep can't list everyone's mapping through *Analyze in Excel*.
* Production upgrade: map **Entra ID security groups** to roles in the service, and keep `Security User`
  in a SharePoint list or HR feed instead of an M literal.

### Why both `Country` and `Customer` are filtered for market analysts
Filters flow from dimension to fact. A rule on `Country` alone hides other markets' **sales**, but the
`Customer` slicer would still list every customer name with a blank value. **Secure every dimension
that contains sensitive members, not just the fact.**

### Why `Targets` = `FALSE()` for market analysts
Targets have no customer or market dimension. Without this rule a Europe analyst would see the
*global* target next to *European* sales, which is misleading. `FALSE()` blanks it, and the
`[Target Amount]` measure blanks itself whenever a Customer or Country filter is active.

### What OLS does to the report
Users in a restricted role get **"Can't display the visual / field doesn't exist"** on every visual that uses
`[COGS]`, `[Gross Margin]`, `[P&L Value]` and so on. Those measures reference `Sales[Cost Amount]` and are
restricted automatically. That's why all cost-based visuals are on one page (*Profitability*),
which the Power BI **app** hides from the *Sales & Markets* audience (Phase 9).
Field parameters deliberately contain no secured measure.

## Test matrix

Use **Modeling → View as** in Desktop. For `Sales Team`, also tick **Other user** and type the UPN.
Then repeat with **Test as role** in the service. Values are in USD, all dates, no slicers.

| # | View as | Sales Amount | Visible employees | Profitability page | Employee[Birth Date] in field list |
|---|---|---|---|---|---|
| 1 | *(no role, you're the author)* | 1,265,793.04 | 9 | works | visible |
| 2 | Executive | 1,265,793.04 | 9 | works | visible |
| 3 | Sales Team + `andrew.fuller@…` | 1,265,793.04 | 9 (he's the top) | errors (OLS) | hidden |
| 4 | Sales Team + `steven.buchanan@…` | **344,581.71** | Steven, Michael, Robert, Anne | errors (OLS) | hidden |
| 5 | Sales Team + `nancy.davolio@…` | **192,107.60** | Nancy | errors (OLS) | hidden |
| 6 | Sales Team + `someone.else@…` | *(blank)* | none | errors (OLS) | hidden |
| 7 | Market Analyst - Europe | **774,574.56** | 9 (employees aren't filtered) | errors (OLS) | hidden |
| 8 | Market Analyst - Americas | **491,218.48** | 9 | errors (OLS) | hidden |
| 9 | Market Analyst - Europe | `[Target Amount]` blank | — | — | — |

Put the measures from `dax/13_measures_ui_and_security.dax` (`[Current User]`, `[Current Employee]`,
`[Visible Employees]`, `[Visible Markets]`, `[Visible Sales Rows]`) on the *About & Security* page.
Then a screenshot of each test row shows the evidence.

## Service checklist

- [ ] Workspace users who should be restricted are **Viewers** (or consume through the app). Admin, Member and Contributor bypass RLS and OLS.
- [ ] Every viewer is in **exactly one** role. Executives are in `Executive`.
- [ ] Role members are assigned under *Semantic model → … → Security* (Desktop roles have no members).
- [ ] *Test as role* run for every role, plus *Now viewing as* a specific person for `Sales Team`.
- [ ] Q&A is switched **off** for the semantic model, and dashboards have no Q&A box (Q&A isn't supported with OLS).
- [ ] Don't use **Publish to web** with this report. It's public and anonymous, and it ignores your security intent.
