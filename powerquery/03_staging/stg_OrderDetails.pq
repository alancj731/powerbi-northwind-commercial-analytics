// Query name : stg_OrderDetails       Group: 03 Staging             Load: OFF
let
    Source = src_Northwind{[Name = "Order_Details", Signature = "table"]}[Data],
    SelectedColumns = Table.SelectColumns(Source, {"OrderID", "ProductID", "UnitPrice", "Quantity", "Discount"}),
    Renamed = Table.RenameColumns(
        SelectedColumns,
        {{"OrderID", "Order ID"}, {"ProductID", "Product ID"}, {"UnitPrice", "Unit Price"}}
    ),
    // Discount is stored as a single-precision float in Northwind (0.15 -> 0.150000006).
    // Rounding to 2 decimals removes the float noise before it reaches the model.
    CleanDiscount = Table.TransformColumns(Renamed, {{"Discount", each Number.Round(_, 2), Percentage.Type}}),
    Typed = Table.TransformColumnTypes(
        CleanDiscount,
        {{"Order ID", Int64.Type}, {"Product ID", Int64.Type}, {"Unit Price", Currency.Type}, {"Quantity", Int64.Type}}
    )
in
    Typed
