// Query name : Targets                Group: 05 Facts               Load: ON
// Grain: Month x Employee x Category - COARSER than Sales (day x product).
// DAX handles the granularity mismatch (see dax/05_measures_targets.dax).
let
    Source = stg_SalesTargets,
    Typed = Table.TransformColumnTypes(
        Source,
        {{"Month Start", type date}, {"Employee ID", Int64.Type}, {"Category ID", Int64.Type}, {"Target Amount", Currency.Type}}
    )
in
    Typed
