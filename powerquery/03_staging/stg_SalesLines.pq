// Query name : stg_SalesLines         Group: 03 Staging             Load: OFF
// Order lines joined to their order header, with line amounts. Shared by the Sales fact
// and by the Customer dimension (RFM stats) so the logic lives in exactly one place.
let
    Joined = Table.NestedJoin(stg_OrderDetails, {"Order ID"}, stg_Orders, {"Order ID"}, "Order", JoinKind.Inner),
    Expanded = Table.ExpandTableColumn(
        Joined,
        "Order",
        {"Customer ID", "Employee ID", "Shipper ID", "Order Date", "Required Date", "Ship Date", "Freight"}
    ),
    GrossAmount = Table.AddColumn(Expanded, "Gross Amount", each [Unit Price] * [Quantity], Currency.Type),
    NetAmount = Table.AddColumn(GrossAmount, "Net Amount", each [Gross Amount] * (1 - [Discount]), Currency.Type),
    DiscountAmount = Table.AddColumn(NetAmount, "Discount Amount", each [Gross Amount] - [Net Amount], Currency.Type)
in
    DiscountAmount
