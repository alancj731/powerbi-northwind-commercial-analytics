// Query name : Country                Group: 04 Dimensions          Load: ON
// One row per Northwind customer country, enriched with World Bank metadata.
// Market = business grouping used by the static RLS roles.
let
    NorthwindCountries = Table.Distinct(Table.SelectColumns(stg_Customers, {"Country"})),

    // Northwind and the World Bank spell three countries differently.
    // A lookup record keeps the mapping explicit and reviewable (see dq_CountryFuzzySuggestions
    // for how fuzzy matching helps you FIND such mismatches in the first place).
    NameFixes = [UK = "United Kingdom", USA = "United States", Venezuela = "Venezuela, RB"],
    WithMatchName = Table.AddColumn(
        NorthwindCountries,
        "Match Name",
        each Record.FieldOrDefault(NameFixes, [Country], [Country]),
        type text
    ),
    Merged = Table.NestedJoin(
        WithMatchName, {"Match Name"},
        stg_WorldBankCountries, {"Country Name (World Bank)"},
        "WB", JoinKind.LeftOuter
    ),
    Expanded = Table.ExpandTableColumn(
        Merged,
        "WB",
        {"Country ISO3", "Country ISO2", "World Bank Region", "Income Level", "Capital City", "Latitude", "Longitude"}
    ),
    WithMarket = Table.AddColumn(
        Expanded,
        "Market",
        each
            if [World Bank Region] = "Europe & Central Asia" then "Europe"
            else if [World Bank Region] = "North America" then "North America"
            else if [World Bank Region] = "Latin America & Caribbean" then "Latin America"
            else "Rest of World",
        type text
    ),
    // Flag image for tables/cards. Set the column's Data category to "Image URL" in the model.
    WithFlag = Table.AddColumn(
        WithMarket,
        "Flag URL",
        each if [Country ISO2] = null then null else "https://flagcdn.com/w80/" & Text.Lower([Country ISO2]) & ".png",
        type text
    ),
    Removed = Table.RemoveColumns(WithFlag, {"Match Name"}),
    Reordered = Table.ReorderColumns(
        Removed,
        {"Country ISO3", "Country", "Country ISO2", "Market", "World Bank Region", "Income Level", "Capital City", "Latitude", "Longitude", "Flag URL"}
    )
in
    Reordered
