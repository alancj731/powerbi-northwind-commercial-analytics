// Query name : dq_UnmatchedCountries  Group: 06 Data Quality        Load: OFF
// MUST return 0 rows. Any row = a Northwind country that found no World Bank match
// (no ISO code -> no flag, no map position, no population/GDP).
let
    Source = Table.SelectRows(Country, each [Country ISO3] = null)
in
    Source
