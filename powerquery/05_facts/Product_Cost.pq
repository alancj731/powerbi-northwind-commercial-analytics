// Query name : Product Cost           Group: 05 Facts               Load: ON
// Standard unit cost per product. The WHOLE TABLE is hidden from non-executive roles with
// table-level Object-Level Security (Phase 7). Relationship: Product Cost (1) - (1) Product.
// It is a LEAF table (nothing else relates through it), so securing it never breaks a
// relationship chain - OLS refuses to secure a table that sits in the middle of one.
let
    Source = stg_ProductCosts
in
    Source
