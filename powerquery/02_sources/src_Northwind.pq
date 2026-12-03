// Query name : src_Northwind          Group: 02 Sources             Load: OFF
// The OData navigation table. Every Northwind staging query references this ONE query,
// so the service shows a single data source and credentials are set once.
// Implementation = "2.0" is the newer, faster OData connector implementation.
let
    Source = OData.Feed(pNorthwindUrl, null, [Implementation = "2.0"])
in
    Source
