// Query name : stg_FxRates            Group: 03 Staging             Load: OFF
// Raw business-day FX rates for the whole model calendar (capped at today).
let
    StartDate = cfg_ModelDates[CalendarStart],
    Today = Date.From(DateTimeZone.RemoveZone(DateTimeZone.UtcNow())),
    EndDate = List.Min({cfg_ModelDates[CalendarEnd], Today}),
    Rates = fnGetFxRates(StartDate, EndDate, pReportingCurrencies)
in
    Rates
