// Query name : Currency               Group: 04 Dimensions          Load: ON
// Reporting currencies with their display format strings. The DAX measures use
// 'Currency'[Format String] as a DYNAMIC FORMAT STRING, so "€1,234" or "1,234 kr" is
// a real number in the visual (sortable, aggregatable) - not text produced by FORMAT().
// M string escaping: "" inside a string is one literal double quote.
let
    Source = #table(
        type table [
            #"Currency Code" = text,
            #"Currency Name" = text,
            Symbol = text,
            #"Format String" = text,
            #"Sort Order" = Int64.Type
        ],
        {
            {"USD", "US Dollar",         "$",   "$#,0",              1},
            {"EUR", "Euro",              "€",   "€#,0",              2},
            {"GBP", "British Pound",     "£",   "£#,0",              3},
            {"CAD", "Canadian Dollar",   "CA$", """CA$""#,0",        4},
            {"SEK", "Swedish Krona",     "kr",  "#,0"" kr""",        5},
            {"CHF", "Swiss Franc",       "CHF", """CHF ""#,0",       6},
            {"BRL", "Brazilian Real",    "R$",  """R$ ""#,0",        7},
            {"MXN", "Mexican Peso",      "MX$", """MX$""#,0",        8}
        }
    )
in
    Source
