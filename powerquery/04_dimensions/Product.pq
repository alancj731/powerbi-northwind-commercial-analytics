// Query name : Product                Group: 04 Dimensions          Load: ON
// Star-schema dimension: category and supplier are denormalised into the product row.
let
    WithCategory = Table.NestedJoin(stg_Products, {"Category ID"}, stg_Categories, {"Category ID"}, "Cat", JoinKind.LeftOuter),
    ExpandedCategory = Table.ExpandTableColumn(WithCategory, "Cat", {"Category", "Category Description"}),
    WithSupplier = Table.NestedJoin(ExpandedCategory, {"Supplier ID"}, stg_Suppliers, {"Supplier ID"}, "Sup", JoinKind.LeftOuter),
    ExpandedSupplier = Table.ExpandTableColumn(WithSupplier, "Sup", {"Supplier", "Supplier Country"}),
    WithStatus = Table.AddColumn(ExpandedSupplier, "Product Status", each if [Discontinued] then "Discontinued" else "Active", type text),
    WithStock = Table.AddColumn(
        WithStatus,
        "Stock Status",
        each
            if [Units In Stock] = 0 then "Out of Stock"
            else if [Units In Stock] <= [Reorder Level] then "Reorder"
            else "In Stock",
        type text
    ),
    Removed = Table.RemoveColumns(WithStock, {"Discontinued", "Supplier ID"})
in
    Removed
