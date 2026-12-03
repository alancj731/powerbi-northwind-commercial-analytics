// Query name : cfg_ModelDates         Group: 00 Parameters          Load: OFF
// A record (not a table) holding the model calendar boundaries.
// Built ONLY from parameters - never from data - so no query has to read Northwind to know the
// date range. That keeps the Frankfurter call free of cross-source dependencies (no Formula.Firewall).
let
    NorthwindFirstYear = 1996,
    NorthwindLastYear = 1998,
    Result = [
        CalendarStart = #date(NorthwindFirstYear + pYearOffset, 1, 1),
        CalendarEnd = #date(NorthwindLastYear + pYearOffset, 12, 31)
    ]
in
    Result
