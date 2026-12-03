// Query name : Country Indicator      Group: 05 Facts               Load: ON
// Grain: Country x Year x Indicator (long format: add indicators without changing the model).
// The inner join keeps only countries present in the Country dimension, so the relationship
// never meets an unknown key (which would add a "(Blank)" member to Country slicers).
let
    Joined = Table.NestedJoin(stg_WorldBankIndicators, {"Country ISO3"}, Country, {"Country ISO3"}, "C", JoinKind.Inner),
    Removed = Table.RemoveColumns(Joined, {"C"})
in
    Removed
