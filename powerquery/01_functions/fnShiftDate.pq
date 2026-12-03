// Query name : fnShiftDate            Group: 01 Functions           Load: n/a (function)
// Shifts a Northwind date into the present by N years.
//
// WHY this function exists - a classic Power Query bug:
//   OData returns Northwind dates as datetimezone values in UTC ("1996-07-04T00:00:00Z").
//   Date.From(datetimezone) converts to the LOCAL time zone first, so on a VM set to e.g.
//   UTC-6 the order date silently becomes 1996-07-03. The Power BI service runs in UTC,
//   so Desktop and Service would even disagree. DateTimeZone.RemoveZone keeps the clock time
//   as-is and drops the offset -> the date never moves.
//
// The documentation metadata below shows up when you select the function in Power Query.
let
    ShiftDate = (value as any, yearOffset as number) as nullable date =>
        let
            AsDate =
                if value = null then null
                else if value is datetimezone then Date.From(DateTimeZone.RemoveZone(value))
                else Date.From(value)
        in
            if AsDate = null then null else Date.AddYears(AsDate, yearOffset),

    ShiftDateType = type function (
        value as (type any meta [
            Documentation.FieldCaption = "Source value",
            Documentation.FieldDescription = "A date, datetime or datetimezone value from Northwind (null allowed)."
        ]),
        yearOffset as (type number meta [
            Documentation.FieldCaption = "Year offset",
            Documentation.FieldDescription = "Number of years to add. Use a multiple of 28 to keep weekdays and leap days aligned."
        ])
    ) as nullable date meta [
        Documentation.Name = "fnShiftDate",
        Documentation.LongDescription = "Converts a Northwind date/datetime/datetimezone to a date WITHOUT time-zone conversion, then adds the given number of years.",
        Documentation.Examples = {
            [Description = "Shift the first Northwind order", Code = "fnShiftDate(#datetimezone(1996, 7, 4, 0, 0, 0, 0, 0), 28)", Result = "#date(2024, 7, 4)"],
            [Description = "Leap day stays a leap day", Code = "fnShiftDate(#date(1996, 2, 29), 28)", Result = "#date(2024, 2, 29)"]
        }
    ]
in
    Value.ReplaceType(ShiftDate, ShiftDateType)
