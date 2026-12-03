// Query name : stg_WorldBankCountries Group: 03 Staging             Load: OFF
// Country metadata: ISO codes, region, income level, capital coordinates.
// Gotchas handled here:
//   * the region text has a trailing space ("Latin America & Caribbean ") -> Text.Trim
//   * coordinates arrive as TEXT -> Number.FromText with an explicit culture
//   * 79 rows are aggregates ("World", "Euro area", ...) -> filtered out
let
    Response = Web.Contents(
        "https://api.worldbank.org/v2/",
        [RelativePath = "country", Query = [format = "json", per_page = "400"], Timeout = #duration(0, 0, 5, 0)]
    ),
    Json = Json.Document(Response),
    Countries = Json{1},
    AsTable = Table.FromRecords(
        List.Transform(
            Countries,
            each [
                #"Country ISO3" = [id],
                #"Country ISO2" = [iso2Code],
                #"Country Name (World Bank)" = [name],
                #"World Bank Region" = Text.Trim([region][value]),
                #"Income Level" = Text.Trim([incomeLevel][value]),
                #"Capital City" = [capitalCity],
                Latitude = try Number.FromText([latitude], "en-US") otherwise null,
                Longitude = try Number.FromText([longitude], "en-US") otherwise null
            ]
        ),
        type table [
            #"Country ISO3" = text,
            #"Country ISO2" = text,
            #"Country Name (World Bank)" = text,
            #"World Bank Region" = text,
            #"Income Level" = text,
            #"Capital City" = text,
            Latitude = nullable number,
            Longitude = nullable number
        ]
    ),
    RealCountries = Table.SelectRows(AsTable, each [World Bank Region] <> "Aggregates")
in
    RealCountries
