// Query name : stg_WorldBankIndicators Group: 03 Staging            Load: OFF
// The API calls live in their own query on purpose. "Country Indicator" then only REFERENCES
// this query and the Country query - a query that both calls a web source AND references
// another query is what triggers the Formula.Firewall error.
let
    Indicators = {"SP.POP.TOTL", "NY.GDP.MKTP.CD"},   // population, GDP (current US$)
    PerIndicator = List.Transform(Indicators, each fnGetWorldBankIndicator(_)),
    Combined = Table.Combine(PerIndicator)
in
    Combined
