// Query name : Sales                  Group: 05 Facts               Load: ON
// Grain: one row per ORDER LINE (2,155 rows).
//
// Techniques shown:
//   * Nested-table transformation inside Table.Group: per order we number the lines and
//     ALLOCATE the order-level freight to lines in proportion to line value.
//     -> order-level freight becomes additive at line grain (sum by product/category works).
//   * Merges with a CSV source (standard costs) and a dimension (country key).
//   * Derived business columns (ship status, days to ship, days late) computed once at refresh.
let
    Lines = stg_SalesLines,

    // ---------- 1. Per-order work in a nested table ------------------------------------------
    PerOrder = Table.Group(
        Lines,
        {"Order ID"},
        {
            {
                "Lines",
                (orderLines as table) as table =>
                    let
                        OrderNet = List.Sum(orderLines[Net Amount]),
                        LineCount = Table.RowCount(orderLines),
                        Sorted = Table.Sort(orderLines, {{"Product ID", Order.Ascending}}),
                        Numbered = Table.AddIndexColumn(Sorted, "Line Number", 1, 1, Int64.Type),
                        WithFreight = Table.AddColumn(
                            Numbered,
                            "Freight Allocated",
                            each if OrderNet = 0 then [Freight] / LineCount else [Freight] * [Net Amount] / OrderNet,
                            Currency.Type
                        )
                    in
                        WithFreight,
                type table
            }
        }
    ),
    Combined = Table.Combine(PerOrder[Lines]),

    // ---------- 2. Standard cost -> cost amount (secured later with OLS) -----------------------
    WithCost = Table.NestedJoin(Combined, {"Product ID"}, stg_ProductCosts, {"Product ID"}, "PC", JoinKind.LeftOuter),
    ExpandedCost = Table.ExpandTableColumn(WithCost, "PC", {"Standard Unit Cost"}),
    CostAmount = Table.AddColumn(ExpandedCost, "Cost Amount", each [Quantity] * [Standard Unit Cost], Currency.Type),

    // ---------- 3. Country key (star schema: Sales -> Country directly) -----------------------
    WithCountry = Table.NestedJoin(CostAmount, {"Customer ID"}, Customer, {"Customer ID"}, "Cu", JoinKind.LeftOuter),
    ExpandedCountry = Table.ExpandTableColumn(WithCountry, "Cu", {"Country ISO3"}),

    // ---------- 4. Fulfilment attributes -------------------------------------------------------
    ShipStatus = Table.AddColumn(
        ExpandedCountry,
        "Ship Status",
        each
            if [Ship Date] = null then "Not Shipped"
            else if [Ship Date] > [Required Date] then "Shipped Late"
            else "Shipped On Time",
        type text
    ),
    DaysToShip = Table.AddColumn(
        ShipStatus,
        "Days to Ship",
        each if [Ship Date] = null then null else Duration.Days([Ship Date] - [Order Date]),
        Int64.Type
    ),
    DaysLate = Table.AddColumn(
        DaysToShip,
        "Days Late",
        each if [Ship Status] = "Shipped Late" then Duration.Days([Ship Date] - [Required Date]) else null,
        Int64.Type
    ),

    // ---------- 5. Final shape -----------------------------------------------------------------
    Selected = Table.SelectColumns(
        DaysLate,
        {
            "Order ID", "Line Number", "Order Date", "Required Date", "Ship Date",
            "Customer ID", "Product ID", "Employee ID", "Shipper ID", "Country ISO3",
            "Quantity", "Unit Price", "Discount", "Gross Amount", "Discount Amount", "Net Amount",
            "Freight Allocated", "Cost Amount", "Ship Status", "Days to Ship", "Days Late"
        }
    ),
    Typed = Table.TransformColumnTypes(
        Selected,
        {
            {"Order ID", Int64.Type}, {"Line Number", Int64.Type}, {"Order Date", type date}, {"Required Date", type date},
            {"Ship Date", type date}, {"Customer ID", type text}, {"Product ID", Int64.Type}, {"Employee ID", Int64.Type},
            {"Shipper ID", Int64.Type}, {"Country ISO3", type text}, {"Quantity", Int64.Type}, {"Unit Price", Currency.Type},
            {"Discount", Percentage.Type}, {"Gross Amount", Currency.Type}, {"Discount Amount", Currency.Type},
            {"Net Amount", Currency.Type}, {"Freight Allocated", Currency.Type}, {"Cost Amount", Currency.Type},
            {"Ship Status", type text}, {"Days to Ship", Int64.Type}, {"Days Late", Int64.Type}
        }
    )
in
    Typed
