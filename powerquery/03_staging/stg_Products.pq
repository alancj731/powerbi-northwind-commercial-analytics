// Query name : stg_Products           Group: 03 Staging             Load: OFF
let
    Source = src_Northwind{[Name = "Products", Signature = "table"]}[Data],
    SelectedColumns = Table.SelectColumns(
        Source,
        {"ProductID", "ProductName", "SupplierID", "CategoryID", "QuantityPerUnit", "UnitPrice", "UnitsInStock", "UnitsOnOrder", "ReorderLevel", "Discontinued"}
    ),
    Renamed = Table.RenameColumns(
        SelectedColumns,
        {
            {"ProductID", "Product ID"}, {"ProductName", "Product Name"}, {"SupplierID", "Supplier ID"},
            {"CategoryID", "Category ID"}, {"QuantityPerUnit", "Quantity Per Unit"}, {"UnitPrice", "List Price"},
            {"UnitsInStock", "Units In Stock"}, {"UnitsOnOrder", "Units On Order"}, {"ReorderLevel", "Reorder Level"}
        }
    ),
    Typed = Table.TransformColumnTypes(
        Renamed,
        {
            {"Product ID", Int64.Type}, {"Product Name", type text}, {"Supplier ID", Int64.Type}, {"Category ID", Int64.Type},
            {"Quantity Per Unit", type text}, {"List Price", Currency.Type}, {"Units In Stock", Int64.Type},
            {"Units On Order", Int64.Type}, {"Reorder Level", Int64.Type}, {"Discontinued", type logical}
        }
    )
in
    Typed
