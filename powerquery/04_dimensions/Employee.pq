// Query name : Employee               Group: 04 Dimensions          Load: ON
// Includes a SELF-MERGE (the table joined to itself) to resolve the manager's name.
// The parent-child hierarchy (PATH) is added later as DAX calculated columns.
// Birth Date / Home Phone / Address are PII -> hidden with Object-Level Security (Phase 7).
let
    WithName = Table.AddColumn(stg_Employees, "Employee Name", each [First Name] & " " & [Last Name], type text),
    WithInitials = Table.AddColumn(WithName, "Initials", each Text.Start([First Name], 1) & Text.Start([Last Name], 1), type text),
    Managers = Table.SelectColumns(WithInitials, {"Employee ID", "Employee Name"}),
    SelfJoined = Table.NestedJoin(WithInitials, {"Reports To ID"}, Managers, {"Employee ID"}, "Mgr", JoinKind.LeftOuter),
    ExpandedManager = Table.ExpandTableColumn(SelfJoined, "Mgr", {"Employee Name"}, {"Manager Name"}),
    TopOfHierarchy = Table.ReplaceValue(ExpandedManager, null, "(none)", Replacer.ReplaceValue, {"Manager Name"}),
    Typed = Table.TransformColumnTypes(TopOfHierarchy, {{"Manager Name", type text}})
in
    Typed
