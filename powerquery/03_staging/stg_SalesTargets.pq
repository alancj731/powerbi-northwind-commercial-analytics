// Query name : stg_SalesTargets       Group: 03 Staging             Load: OFF
// Synthetic monthly targets in the ORIGINAL Northwind calendar, shifted with the same
// parameter as the orders - change pYearOffset once and everything stays aligned.
let
    Source = fnGetRepoCsv("sales_targets.csv"),
    Typed = Table.TransformColumnTypes(
        Source,
        {{"MonthStart", type date}, {"EmployeeID", Int64.Type}, {"CategoryID", Int64.Type}, {"TargetAmountUSD", Currency.Type}},
        "en-US"
    ),
    Shifted = Table.TransformColumns(Typed, {{"MonthStart", each fnShiftDate(_, pYearOffset), type date}}),
    Renamed = Table.RenameColumns(
        Shifted,
        {{"MonthStart", "Month Start"}, {"EmployeeID", "Employee ID"}, {"CategoryID", "Category ID"}, {"TargetAmountUSD", "Target Amount"}}
    )
in
    Renamed
