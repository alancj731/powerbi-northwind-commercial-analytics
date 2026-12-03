// Query name : Date                   Group: 04 Dimensions          Load: ON
// A complete calendar (whole years) generated in M - no gaps, as DAX time intelligence requires.
// After loading: Table tools > Mark as date table > Date column.
//
// Technique: all attributes are produced by ONE Table.AddColumn that returns a record,
// then expanded - one pass over the rows instead of ~25 separate steps.
let
    StartDate = cfg_ModelDates[CalendarStart],
    EndDate = cfg_ModelDates[CalendarEnd],
    DayCount = Duration.Days(EndDate - StartDate) + 1,
    Dates = List.Dates(StartDate, DayCount, #duration(1, 0, 0, 0)),
    Base = #table(type table [Date = date], List.Transform(Dates, each {_})),

    Attributes = Table.AddColumn(
        Base,
        "Attributes",
        each
            let
                d = [Date],
                y = Date.Year(d),
                m = Date.Month(d),
                q = Date.QuarterOfYear(d),
                dow = Date.DayOfWeek(d, Day.Monday),                    // 0 = Monday ... 6 = Sunday
                isoThursday = Date.AddDays(d, 3 - dow),                 // ISO week belongs to the year of its Thursday
                fiscalYear = if m >= pFiscalYearStartMonth then y + 1 else y,
                fiscalMonth = Number.Mod(m - pFiscalYearStartMonth + 12, 12) + 1
            in
                [
                    Year = y,
                    #"Quarter Number" = q,
                    Quarter = "Q" & Text.From(q),
                    #"Year Quarter" = Text.From(y) & " Q" & Text.From(q),
                    #"Year Quarter Number" = y * 10 + q,
                    #"Month Number" = m,
                    #"Month Name" = Date.MonthName(d, "en-US"),
                    #"Month Short" = Text.Start(Date.MonthName(d, "en-US"), 3),
                    #"Year Month" = Text.Start(Date.MonthName(d, "en-US"), 3) & " " & Text.From(y),
                    #"Year Month Number" = y * 100 + m,
                    #"Month Sequence" = y * 12 + m - 1,                    // consecutive integer, handy for month math
                    #"Month Start" = Date.StartOfMonth(d),
                    #"Month End" = Date.EndOfMonth(d),
                    #"Day of Month" = Date.Day(d),
                    #"Day of Week Number" = dow + 1,
                    #"Day Name" = Date.DayOfWeekName(d, "en-US"),
                    #"Day Short" = Text.Start(Date.DayOfWeekName(d, "en-US"), 3),
                    #"Is Weekend" = dow >= 5,
                    #"ISO Week Number" = Number.IntegerDivide(Date.DayOfYear(isoThursday) - 1, 7) + 1,
                    #"ISO Year" = Date.Year(isoThursday),
                    #"Fiscal Year Number" = fiscalYear,
                    #"Fiscal Year" = "FY" & Text.From(fiscalYear),
                    #"Fiscal Month Number" = fiscalMonth,
                    #"Fiscal Quarter" = "FQ" & Text.From(Number.RoundUp(fiscalMonth / 3))
                ]
    ),
    FieldNames = Record.FieldNames(Attributes{0}[Attributes]),
    Expanded = Table.ExpandRecordColumn(Attributes, "Attributes", FieldNames),
    Typed = Table.TransformColumnTypes(
        Expanded,
        {
            {"Date", type date}, {"Year", Int64.Type}, {"Quarter Number", Int64.Type}, {"Quarter", type text},
            {"Year Quarter", type text}, {"Year Quarter Number", Int64.Type}, {"Month Number", Int64.Type},
            {"Month Name", type text}, {"Month Short", type text}, {"Year Month", type text},
            {"Year Month Number", Int64.Type}, {"Month Sequence", Int64.Type}, {"Month Start", type date},
            {"Month End", type date}, {"Day of Month", Int64.Type}, {"Day of Week Number", Int64.Type},
            {"Day Name", type text}, {"Day Short", type text}, {"Is Weekend", type logical},
            {"ISO Week Number", Int64.Type}, {"ISO Year", Int64.Type}, {"Fiscal Year Number", Int64.Type},
            {"Fiscal Year", type text}, {"Fiscal Month Number", Int64.Type}, {"Fiscal Quarter", type text}
        }
    )
in
    Typed
