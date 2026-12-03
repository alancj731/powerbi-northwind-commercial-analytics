// Query name : stg_Suppliers          Group: 03 Staging             Load: OFF
let
    Source = src_Northwind{[Name = "Suppliers", Signature = "table"]}[Data],
    SelectedColumns = Table.SelectColumns(Source, {"SupplierID", "CompanyName", "Country"}),
    Renamed = Table.RenameColumns(
        SelectedColumns,
        {{"SupplierID", "Supplier ID"}, {"CompanyName", "Supplier"}, {"Country", "Supplier Country"}}
    ),
    Typed = Table.TransformColumnTypes(
        Renamed,
        {{"Supplier ID", Int64.Type}, {"Supplier", type text}, {"Supplier Country", type text}}
    )
in
    Typed
