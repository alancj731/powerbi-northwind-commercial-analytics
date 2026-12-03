// Query name : dq_OrphanKeys          Group: 06 Data Quality        Load: OFF
// MUST return 0 for every check. Left-anti joins find fact keys without a dimension row
// (referential-integrity violations that would show up as "(Blank)" in visuals).
let
    AntiCount = (fact as table, factKey as text, dimension as table, dimensionKey as text) as number =>
        Table.RowCount(Table.NestedJoin(fact, {factKey}, dimension, {dimensionKey}, "x", JoinKind.LeftAnti)),
    Result = #table(
        type table [Check = text, #"Orphan Rows" = Int64.Type],
        {
            {"Sales -> Customer", AntiCount(Sales, "Customer ID", Customer, "Customer ID")},
            {"Sales -> Product", AntiCount(Sales, "Product ID", Product, "Product ID")},
            {"Sales -> Employee", AntiCount(Sales, "Employee ID", Employee, "Employee ID")},
            {"Sales -> Shipper", AntiCount(Sales, "Shipper ID", Shipper, "Shipper ID")},
            {"Sales -> Country", AntiCount(Sales, "Country ISO3", Country, "Country ISO3")},
            {"Targets -> Employee", AntiCount(Targets, "Employee ID", Employee, "Employee ID")},
            {"Sales -> Product Cost", AntiCount(Sales, "Product ID", #"Product Cost", "Product ID")}
        }
    )
in
    Result
