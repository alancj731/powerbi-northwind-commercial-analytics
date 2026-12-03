# Security scripts

| File | What it is |
|---|---|
| `roles.tmdl` | The complete RLS + OLS definition of all four roles, as a **TMDL view script**. |
| `../13_measures_ui_and_security.dax` | Helper measures (`[Current User]`, `[Current Employee]`, `[Visible Markets]` …) for the *About & Security* page. |
| `../14_validation_queries.dax` | The numbers each role must see (section 3 and 4). |

The design, the test matrix and the expected numbers per role are in
[`docs/security-model.md`](../../docs/security-model.md).

## Option A: apply with TMDL view (recommended, no external tool)

1. Power BI Desktop → **TMDL view** (left rail) → **+** new script tab.
2. Paste the whole of `roles.tmdl`. It starts with `createOrReplace` and uses **tab** indentation; keep both.
3. **Preview** → check that 4 roles are listed → **Apply**.
4. **Modeling → Manage roles** shows the 4 roles with their row filters. The OLS settings
   (`metadataPermission: none`) can't be shown in that dialog, but they are active.
5. Save. In a PBIP project the roles now appear as text under
   `report/<name>.SemanticModel/definition/roles/` and can be reviewed in git.

> TMDL scripts don't accept `//` comments. That's why the explanation is in this README
> and not in the `.tmdl` file.

## Option B: Desktop UI + Tabular Editor 2 (the classic way)

**RLS:** Modeling → Manage roles → New. Switch the rule editor to **DAX** and enter the filter
expressions exactly as they appear after `tablePermission <Table> =` in `roles.tmdl`.

**OLS:** Power BI Desktop has no UI for OLS. Use Tabular Editor 2 (free):

1. External tools → Tabular Editor (it connects to the open model).
2. Model → Roles → *role* → **Table Permissions**.
3. For a whole table (`Product Cost`): set the table's permission to **None**.
4. For a column (`Sales[Cost Amount]`, `Employee[Birth Date]`, `Employee[Home Phone]`, `Employee[Address]`):
   expand the table → select the column → **Object Level Security** for the role → **None**.
5. Ctrl+S saves back into Power BI Desktop.

## Rules to remember

* **One user, one role.** RLS and OLS that come from *different* roles can't be combined (query-time error).
  That's why every non-executive role carries its own complete OLS block.
* **Workspace roles bypass security.** RLS and OLS apply only to **Viewers** and to people who
  consume the report through an app or a share. Admin, Member and Contributor see everything,
  so test with a Viewer account or *Test as role*.
* **Every viewer needs a role.** Once a model has roles, a viewer who isn't in any role sees
  *no data*. Executives therefore get an explicit `Executive` role with no filters.
* **Secure dimensions, not just facts.** The market roles filter `Country` *and* `Customer`.
  A filter on `Country` alone would hide other markets' sales but still list their customer names.
* **Measures inherit OLS.** `[COGS]`, `[Gross Margin]`, `[P&L Value]` … reference `Sales[Cost Amount]`,
  so OLS restricts them automatically.
* **Unsupported with OLS:** the Q&A, Smart Narrative and Quick Insights visuals.
