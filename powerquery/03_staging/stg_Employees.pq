// Query name : stg_Employees          Group: 03 Staging             Load: OFF
let
    Source = src_Northwind{[Name = "Employees", Signature = "table"]}[Data],
    SelectedColumns = Table.SelectColumns(
        Source,
        {"EmployeeID", "FirstName", "LastName", "Title", "BirthDate", "HireDate", "Address", "City", "Country", "HomePhone", "ReportsTo"}
    ),
    ShiftedDates = Table.TransformColumns(
        SelectedColumns,
        {
            {"BirthDate", each fnShiftDate(_, pYearOffset), type date},
            {"HireDate", each fnShiftDate(_, pYearOffset), type date}
        }
    ),
    Renamed = Table.RenameColumns(
        ShiftedDates,
        {
            {"EmployeeID", "Employee ID"}, {"FirstName", "First Name"}, {"LastName", "Last Name"},
            {"BirthDate", "Birth Date"}, {"HireDate", "Hire Date"}, {"HomePhone", "Home Phone"},
            {"ReportsTo", "Reports To ID"}
        }
    ),
    // Northwind stores multi-line addresses with CR/LF characters
    CleanAddress = Table.TransformColumns(Renamed, {{"Address", each Text.Clean(Text.Replace(_, "#(cr)#(lf)", ", ")), type text}}),
    Typed = Table.TransformColumnTypes(
        CleanAddress,
        {
            {"Employee ID", Int64.Type}, {"First Name", type text}, {"Last Name", type text}, {"Title", type text},
            {"City", type text}, {"Country", type text}, {"Home Phone", type text}, {"Reports To ID", Int64.Type}
        }
    )
in
    Typed
