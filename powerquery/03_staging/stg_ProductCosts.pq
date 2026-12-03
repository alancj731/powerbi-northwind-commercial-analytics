// Query name : stg_ProductCosts       Group: 03 Staging             Load: OFF
// Synthetic standard costs (see scripts/generate_synthetic_data.py).
// The "en-US" culture argument matters: on a VM with e.g. a French or German locale,
// "9.66" would otherwise be read as 966 or fail.
let
    Source = fnGetRepoCsv("product_costs.csv"),
    Typed = Table.TransformColumnTypes(
        Source,
        {
            {"ProductID", Int64.Type}, {"ProductName", type text},
            {"StandardUnitCostUSD", Currency.Type}, {"CostRatioOfListPrice", type number}
        },
        "en-US"
    ),
    Renamed = Table.RenameColumns(
        Typed,
        {
            {"ProductID", "Product ID"}, {"StandardUnitCostUSD", "Standard Unit Cost"},
            {"CostRatioOfListPrice", "Cost Ratio of List Price"}
        }
    ),
    Removed = Table.RemoveColumns(Renamed, {"ProductName"})
in
    Removed
