// Query name : dq_CountryFuzzySuggestions  Group: 06 Data Quality   Load: OFF
// Fuzzy matching as a DISCOVERY tool: for every Northwind country, list the closest
// World Bank names with a similarity score. This is how you would spot that "Venezuela"
// is "Venezuela, RB" at the World Bank - then you add it to NameFixes in the Country query.
// (Fuzzy matches are kept OUT of the production join on purpose: a deterministic mapping
//  can't silently change when the World Bank renames a country.)
let
    NorthwindCountries = Table.Distinct(Table.SelectColumns(stg_Customers, {"Country"})),
    WorldBankNames = Table.SelectColumns(stg_WorldBankCountries, {"Country Name (World Bank)", "Country ISO3"}),
    Fuzzy = Table.FuzzyNestedJoin(
        NorthwindCountries, {"Country"},
        WorldBankNames, {"Country Name (World Bank)"},
        "Candidates",
        JoinKind.LeftOuter,
        [IgnoreCase = true, IgnoreSpace = true, Threshold = 0.5, NumberOfMatches = 3, SimilarityColumnName = "Similarity"]
    ),
    Expanded = Table.ExpandTableColumn(Fuzzy, "Candidates", {"Country Name (World Bank)", "Country ISO3", "Similarity"}),
    // Exact matches are not interesting - show only names that are not identical
    NotExact = Table.SelectRows(Expanded, each [Country] <> [#"Country Name (World Bank)"]),
    Sorted = Table.Sort(NotExact, {{"Country", Order.Ascending}, {"Similarity", Order.Descending}})
in
    Sorted
