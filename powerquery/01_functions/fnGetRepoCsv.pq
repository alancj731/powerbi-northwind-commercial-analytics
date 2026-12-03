// Query name : fnGetRepoCsv           Group: 01 Functions           Load: n/a (function)
// Reads a CSV file from the /data folder of your public GitHub repo (see pRepoRawBaseUrl).
// Hosting the small synthetic files on GitHub keeps EVERY source in the model a cloud source,
// so scheduled refresh in the Power BI service works without an on-premises data gateway.
//
// Example: fnGetRepoCsv("product_costs.csv")
let
    GetRepoCsv = (fileName as text) as table =>
        let
            Source = Web.Contents(pRepoRawBaseUrl, [RelativePath = fileName]),
            Csv = Csv.Document(Source, [Delimiter = ",", Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
            Promoted = Table.PromoteHeaders(Csv, [PromoteAllScalars = true])
        in
            Promoted
in
    GetRepoCsv
