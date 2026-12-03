// Query name : stg_Customers          Group: 03 Staging             Load: OFF
let
    Source = src_Northwind{[Name = "Customers", Signature = "table"]}[Data],
    SelectedColumns = Table.SelectColumns(
        Source,
        {"CustomerID", "CompanyName", "ContactName", "ContactTitle", "City", "Region", "Country", "Phone"}
    ),
    Renamed = Table.RenameColumns(
        SelectedColumns,
        {
            {"CustomerID", "Customer ID"}, {"CompanyName", "Customer Name"}, {"ContactName", "Contact Name"},
            {"ContactTitle", "Contact Title"}, {"Region", "State/Region"}
        }
    ),
    Trimmed = Table.TransformColumns(Renamed, {{"Customer Name", Text.Trim, type text}, {"City", Text.Trim, type text}}),
    Typed = Table.TransformColumnTypes(
        Trimmed,
        {
            {"Customer ID", type text}, {"Contact Name", type text}, {"Contact Title", type text},
            {"State/Region", type text}, {"Country", type text}, {"Phone", type text}
        }
    )
in
    Typed
