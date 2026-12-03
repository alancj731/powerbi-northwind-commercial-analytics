// Query name : stg_Orders             Group: 03 Staging             Load: OFF
// Order headers. Column selection happens first so it folds into the OData request ($select).
// Right-click the "SelectedColumns" step: folding indicators / Query diagnostics show the $select URL.
let
    Source = src_Northwind{[Name = "Orders", Signature = "table"]}[Data],
    SelectedColumns = Table.SelectColumns(
        Source,
        {"OrderID", "CustomerID", "EmployeeID", "OrderDate", "RequiredDate", "ShippedDate", "ShipVia", "Freight", "ShipCity", "ShipCountry"}
    ),
    ShiftedDates = Table.TransformColumns(
        SelectedColumns,
        {
            {"OrderDate", each fnShiftDate(_, pYearOffset), type date},
            {"RequiredDate", each fnShiftDate(_, pYearOffset), type date},
            {"ShippedDate", each fnShiftDate(_, pYearOffset), type nullable date}
        }
    ),
    Renamed = Table.RenameColumns(
        ShiftedDates,
        {
            {"OrderID", "Order ID"}, {"CustomerID", "Customer ID"}, {"EmployeeID", "Employee ID"},
            {"OrderDate", "Order Date"}, {"RequiredDate", "Required Date"}, {"ShippedDate", "Ship Date"},
            {"ShipVia", "Shipper ID"}, {"ShipCity", "Ship City"}, {"ShipCountry", "Ship Country"}
        }
    ),
    Typed = Table.TransformColumnTypes(
        Renamed,
        {
            {"Order ID", Int64.Type}, {"Customer ID", type text}, {"Employee ID", Int64.Type},
            {"Shipper ID", Int64.Type}, {"Freight", Currency.Type},
            {"Ship City", type text}, {"Ship Country", type text}
        }
    )
in
    Typed
