// Query name : dq_SalesProfile        Group: 06 Data Quality        Load: OFF
// Table.Profile = min / max / average / null count / distinct count for every column.
// Quick sanity check after each change (e.g. Days to Ship never negative, no null Net Amount).
let
    Source = Table.Profile(Sales)
in
    Source
