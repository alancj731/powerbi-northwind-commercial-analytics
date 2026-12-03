// Query name : fnGetWorldBankIndicator  Group: 01 Functions         Load: n/a (function)
// Downloads ONE World Bank indicator for all countries, following the API's pagination.
//
// Techniques shown:
//   * Web.Contents with a STATIC base URL + RelativePath/Query options. A URL built by string
//     concatenation works in Desktop but fails scheduled refresh in the service
//     ("This dataset includes a dynamic data source"). This pattern refreshes fine.
//   * ManualStatusHandling + Value.Metadata to turn HTTP errors into readable M errors.
//   * List.Generate as a "while" loop over API pages.
//   * Table.FromRecords with an explicit table type (typed columns without an extra step).
//   * An explicit Timeout: the API sometimes needs 30-80 s for an uncached request, close to
//     Power Query's default 100 s limit.
//
// Example: fnGetWorldBankIndicator("SP.POP.TOTL")
let
    GetIndicator = (indicatorCode as text) as table =>
        let
            BaseUrl = "https://api.worldbank.org/v2/",
            YearRange = Text.From(pWorldBankStartYear) & ":" & Text.From(pWorldBankEndYear),
            ResultType = type table [
                #"Country ISO3" = text,
                Year = Int64.Type,
                #"Indicator Code" = text,
                #"Indicator Name" = text,
                Value = number
            ],

            GetPage = (pageNumber as number) as list =>
                let
                    Response = Web.Contents(
                        BaseUrl,
                        [
                            RelativePath = "country/all/indicator/" & indicatorCode,
                            Query = [
                                format = "json",
                                date = YearRange,
                                per_page = Text.From(pWorldBankPageSize),
                                page = Text.From(pageNumber)
                            ],
                            ManualStatusHandling = {400, 404, 429, 500, 502, 503},
                            Timeout = #duration(0, 0, 5, 0)
                        ]
                    ),
                    Status = Value.Metadata(Response)[Response.Status],
                    Parsed =
                        if Status <> 200 then
                            error Error.Record(
                                "WorldBank.HttpError",
                                "World Bank API returned HTTP " & Text.From(Status),
                                [Indicator = indicatorCode, Page = pageNumber]
                            )
                        else
                            Json.Document(Response),
                    // A bad indicator code still returns HTTP 200, but with a single "message" element.
                    Validated =
                        if List.Count(Parsed) < 2 then
                            error Error.Record("WorldBank.ApiError", "World Bank API error for " & indicatorCode, Parsed{0})
                        else
                            Parsed
                in
                    Validated,

            FirstPage = GetPage(1),
            PageCount = FirstPage{0}[pages],

            // Each state is a record; Body of the next page is only requested while Page <= PageCount
            // (record fields are lazy, so the call for page PageCount + 1 is never made).
            Pages = List.Generate(
                () => [Page = 1, Body = FirstPage],
                each [Page] <= PageCount,
                each [Page = [Page] + 1, Body = GetPage([Page] + 1)],
                each [Body]{1}
            ),
            Records = if PageCount = 0 then {} else List.Combine(Pages),

            AsTable = Table.FromRecords(
                List.Transform(
                    Records,
                    each [
                        #"Country ISO3" = [countryiso3code],
                        Year = Number.From([date]),
                        #"Indicator Code" = [indicator][id],
                        #"Indicator Name" = [indicator][value],
                        Value = [value]
                    ]
                ),
                ResultType
            ),
            // Aggregates (e.g. "World") have an empty ISO3 code; missing years come back as null.
            RealObservations = Table.SelectRows(AsTable, each [Value] <> null and [Country ISO3] <> "")
        in
            RealObservations
in
    GetIndicator
