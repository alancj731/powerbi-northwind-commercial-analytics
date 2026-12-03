// Query name : fnGetFxRates           Group: 01 Functions           Load: n/a (function)
// Daily USD-based FX rates from the Frankfurter API (European Central Bank reference rates, no key).
// Returns one row per (business day, currency): Date | Currency Code | Rate  (1 USD = Rate units).
//
// Example: fnGetFxRates(#date(2024, 7, 1), #date(2024, 7, 31), "EUR,GBP")
let
    GetFxRates = (startDate as date, endDate as date, symbolsCsv as text) as table =>
        let
            ToIsoText = (d as date) as text => Date.ToText(d, [Format = "yyyy-MM-dd", Culture = "en-US"]),
            Symbols = List.Transform(Text.Split(symbolsCsv, ","), Text.Trim),

            Response = Web.Contents(
                "https://api.frankfurter.dev/v1/",
                [
                    RelativePath = ToIsoText(startDate) & ".." & ToIsoText(endDate),
                    Query = [base = "USD", symbols = Text.Combine(Symbols, ",")],
                    Timeout = #duration(0, 0, 5, 0)
                ]
            ),
            Json = Json.Document(Response),

            // Json[rates] is a record of records: [ #"2024-07-01" = [EUR = 0.93, GBP = 0.79], ... ]
            RatesByDay = Record.ToTable(Json[rates]),
            Expanded = Table.ExpandRecordColumn(RatesByDay, "Value", Symbols),
            Unpivoted = Table.UnpivotOtherColumns(Expanded, {"Name"}, "Currency Code", "Rate"),
            Renamed = Table.RenameColumns(Unpivoted, {{"Name", "Date"}}),
            Typed = Table.TransformColumns(
                Renamed,
                {
                    {"Date", each Date.FromText(_, [Format = "yyyy-MM-dd", Culture = "en-US"]), type date},
                    {"Rate", each Number.From(_), type number}
                }
            ),
            TypedCode = Table.TransformColumnTypes(Typed, {{"Currency Code", type text}})
        in
            TypedCode
in
    GetFxRates
