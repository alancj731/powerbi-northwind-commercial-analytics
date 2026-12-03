// Query name : stg_Categories         Group: 03 Staging             Load: OFF
// The Picture column (an OLE-wrapped bitmap) is dropped: it is large and adds nothing to the model.
let
    Source = src_Northwind{[Name = "Categories", Signature = "table"]}[Data],
    SelectedColumns = Table.SelectColumns(Source, {"CategoryID", "CategoryName", "Description"}),
    Renamed = Table.RenameColumns(
        SelectedColumns,
        {{"CategoryID", "Category ID"}, {"CategoryName", "Category"}, {"Description", "Category Description"}}
    ),
    Typed = Table.TransformColumnTypes(
        Renamed,
        {{"Category ID", Int64.Type}, {"Category", type text}, {"Category Description", type text}}
    )
in
    Typed
