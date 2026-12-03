// Query name : Last Refresh           Group: 04 Dimensions          Load: ON  (hide the table)
// One-row table stamped at refresh time -> "Data refreshed ..." label on every page.
let
    Source = #table(
        type table [#"Last Refresh (UTC)" = datetime],
        {{DateTimeZone.RemoveZone(DateTimeZone.UtcNow())}}
    )
in
    Source
