// Query name : FX Rate                Group: 05 Facts               Load: ON
// Grain: Date x Currency, for EVERY calendar day (the API only publishes business days).
//
// Techniques shown:
//   * cross join of a calendar with a currency list (Table.ExpandListColumn)
//   * gap filling with FillDown/FillUp done PER CURRENCY inside Table.Group - a plain
//     FillDown on the whole table would leak the last EUR rate into the first GBP rows.
//   * synthetic USD rows (rate 1) so DAX never needs an "if USD" special case for lookups.
let
    Symbols = List.Transform(Text.Split(pReportingCurrencies, ","), Text.Trim),
    Raw = stg_FxRates,
    ModelStart = cfg_ModelDates[CalendarStart],
    ModelEnd = cfg_ModelDates[CalendarEnd],

    // Frankfurter snaps the start back to the previous business day (e.g. 2023-12-29),
    // so starting the grid at the first API date guarantees a rate to fill forward from.
    GridStart = List.Min(Raw[Date]),
    GridDates = List.Dates(GridStart, Duration.Days(ModelEnd - GridStart) + 1, #duration(1, 0, 0, 0)),
    Calendar = #table(type table [Date = date], List.Transform(GridDates, each {_})),
    Grid = Table.ExpandListColumn(Table.AddColumn(Calendar, "Currency Code", each Symbols), "Currency Code"),

    Joined = Table.NestedJoin(Grid, {"Date", "Currency Code"}, Raw, {"Date", "Currency Code"}, "Fx", JoinKind.LeftOuter),
    WithRate = Table.ExpandTableColumn(Joined, "Fx", {"Rate"}),

    FilledPerCurrency = Table.Group(
        WithRate,
        {"Currency Code"},
        {
            {
                "Rows",
                each Table.FillUp(Table.FillDown(Table.Sort(_, {{"Date", Order.Ascending}}), {"Rate"}), {"Rate"}),
                type table [Date = date, #"Currency Code" = text, Rate = nullable number]
            }
        }
    ),
    Filled = Table.Combine(FilledPerCurrency[Rows]),

    UsdRows = #table(
        type table [Date = date, #"Currency Code" = text, Rate = number],
        List.Transform(GridDates, each {_, "USD", 1})
    ),
    AllRates = Table.Combine({Filled, UsdRows}),
    InModelRange = Table.SelectRows(AllRates, each [Date] >= ModelStart and [Date] <= ModelEnd),
    Typed = Table.TransformColumnTypes(InModelRange, {{"Date", type date}, {"Currency Code", type text}, {"Rate", type number}})
in
    Typed
