// Query name : stg_Shippers           Group: 03 Staging             Load: OFF
let
    Source = src_Northwind{[Name = "Shippers", Signature = "table"]}[Data],
    SelectedColumns = Table.SelectColumns(Source, {"ShipperID", "CompanyName"}),
    Renamed = Table.RenameColumns(SelectedColumns, {{"ShipperID", "Shipper ID"}, {"CompanyName", "Shipper"}}),
    Typed = Table.TransformColumnTypes(Renamed, {{"Shipper ID", Int64.Type}, {"Shipper", type text}})
in
    Typed
