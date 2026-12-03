// Query name : Customer               Group: 04 Dimensions          Load: ON
// Customer attributes + lifetime stats + RFM segmentation, all computed in Power Query
// ("push logic upstream": static attributes belong in the source/ETL, not in DAX columns).
let
    // ---------- 1. Country keys (and Market for RLS) -----------------------------------------
    WithCountry = Table.NestedJoin(stg_Customers, {"Country"}, Country, {"Country"}, "C", JoinKind.LeftOuter),
    ExpandedCountry = Table.ExpandTableColumn(WithCountry, "C", {"Country ISO3", "Market"}),

    // ---------- 2. Lifetime stats per customer ------------------------------------------------
    Stats = Table.Group(
        stg_SalesLines,
        {"Customer ID"},
        {
            {"First Order Date", each List.Min([Order Date]), type date},
            {"Last Order Date", each List.Max([Order Date]), type date},
            {"Lifetime Orders", each List.Count(List.Distinct([Order ID])), Int64.Type},
            {"Lifetime Sales (USD)", each List.Sum([Net Amount]), Currency.Type}
        }
    ),
    AnalysisDate = List.Max(stg_SalesLines[Order Date]),   // RFM is "as of" the last order in the data
    WithRecency = Table.AddColumn(Stats, "Recency Days", each Duration.Days(AnalysisDate - [Last Order Date]), Int64.Type),

    // ---------- 3. RFM quintile scores (1 = worst, 5 = best) ----------------------------------
    // Table.AddRankColumn ranks rows; rank / rowCount * 5, rounded up, gives a 1..5 quintile.
    AddQuintile = (source as table, valueColumn as text, scoreColumn as text, higherIsBetter as logical) as table =>
        let
            RowCount = Table.RowCount(source),
            Ranked = Table.AddRankColumn(
                source,
                "__Rank",
                {valueColumn, if higherIsBetter then Order.Ascending else Order.Descending},
                [RankKind = RankKind.Competition]
            ),
            Scored = Table.AddColumn(Ranked, scoreColumn, each Number.RoundUp([__Rank] / RowCount * 5), Int64.Type)
        in
            Table.RemoveColumns(Scored, {"__Rank"}),
    WithR = AddQuintile(WithRecency, "Recency Days", "R Score", false),
    WithF = AddQuintile(WithR, "Lifetime Orders", "F Score", true),
    WithM = AddQuintile(WithF, "Lifetime Sales (USD)", "M Score", true),
    WithSegment = Table.AddColumn(
        WithM,
        "RFM Segment",
        each
            if [R Score] >= 4 and [F Score] >= 4 and [M Score] >= 4 then "Champions"
            else if [R Score] >= 3 and [F Score] >= 3 then "Loyal"
            else if [R Score] >= 4 then "New & Promising"
            else if [R Score] <= 2 and [F Score] >= 3 then "At Risk"
            else if [R Score] <= 2 then "Hibernating"
            else "Needs Attention",
        type text
    ),
    WithRfmCode = Table.AddColumn(
        WithSegment,
        "RFM Code",
        each Text.From([R Score]) & Text.From([F Score]) & Text.From([M Score]),
        type text
    ),

    // ---------- 4. Bring stats onto every customer (2 customers never ordered) -------------------
    Joined = Table.NestedJoin(ExpandedCountry, {"Customer ID"}, WithRfmCode, {"Customer ID"}, "S", JoinKind.LeftOuter),
    ExpandedStats = Table.ExpandTableColumn(
        Joined,
        "S",
        {"First Order Date", "Last Order Date", "Lifetime Orders", "Lifetime Sales (USD)", "Recency Days",
         "R Score", "F Score", "M Score", "RFM Segment", "RFM Code"}
    ),
    NoPurchases = Table.ReplaceValue(ExpandedStats, null, "No Purchases", Replacer.ReplaceValue, {"RFM Segment"}),
    WithCohort = Table.AddColumn(
        NoPurchases,
        "Cohort Month",
        each if [First Order Date] = null then null else Date.StartOfMonth([First Order Date]),
        type nullable date
    ),
    SegmentOrder = Table.AddColumn(
        WithCohort,
        "RFM Segment Order",
        each List.PositionOf({"Champions", "Loyal", "New & Promising", "Needs Attention", "At Risk", "Hibernating", "No Purchases"}, [RFM Segment]) + 1,
        Int64.Type
    ),
    Typed = Table.TransformColumnTypes(
        SegmentOrder,
        {
            {"Country ISO3", type text}, {"Market", type text}, {"First Order Date", type date}, {"Last Order Date", type date},
            {"Lifetime Orders", Int64.Type}, {"Lifetime Sales (USD)", Currency.Type}, {"Recency Days", Int64.Type},
            {"R Score", Int64.Type}, {"F Score", Int64.Type}, {"M Score", Int64.Type}, {"RFM Segment", type text}, {"RFM Code", type text}
        }
    )
in
    Typed
