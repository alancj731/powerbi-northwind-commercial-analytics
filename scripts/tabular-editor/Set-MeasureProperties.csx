// =====================================================================================
// Tabular Editor 2 / 3 - C# script
// Sets display folder, static format string and description for every measure in bulk.
//
// HOW: Power BI Desktop > External tools > Tabular Editor > "C# Script" tab > paste > Run (F5)
//      > Ctrl+S to save back to Desktop.
//
// Money measures get the neutral static format "#,0" (correct in every currency; the page
// subtitle says which currency). Then give the HEADLINE money measures a DYNAMIC format
// string in Desktop (Measure tools > Format > Dynamic) - list in GUIDE.md, Phase 4.7:
//      SELECTEDVALUE ( 'Currency'[Format String], "$#,0" )
// Text measures (labels, SVG, colours) keep an empty format string.
// =====================================================================================

var spec = new Dictionary<string, string[]>
{
    // name                                 { display folder,          format string,        description }
    { "Selected Currency",             new[] { "00 Helpers",          "",                   "Currency code chosen in the Currency slicer (USD when none or many)." } },
    { "FX Rate (Selected)",            new[] { "00 Helpers",          "0.0000",             "USD -> selected currency rate for the date(s) in context." } },
    { "Last Sale Date",                new[] { "00 Helpers",          "yyyy-mm-dd",         "Last order date visible to the current user." } },
    { "Sales Amount (USD)",            new[] { "00 Helpers",          "$#,0",               "Net sales in USD regardless of the currency slicer." } },
    { "Target Amount (Base)",          new[] { "00 Helpers",          "#,0",                   "Converted target without granularity guard - do not use in visuals." } },

    { "Sales Amount",                  new[] { "01 Sales",            "#,0",                   "Net sales after discounts, in the reporting currency (daily FX rate)." } },
    { "Gross Amount",                  new[] { "01 Sales",            "#,0",                   "Sales at list price before discounts." } },
    { "Discount Amount",               new[] { "01 Sales",            "#,0",                   "Gross Amount - Sales Amount." } },
    { "Discount %",                    new[] { "01 Sales",            "0.0%",               "Discount Amount / Gross Amount." } },
    { "Quantity",                      new[] { "01 Sales",            "#,0",                "Units sold." } },
    { "Orders",                        new[] { "01 Sales",            "#,0",                "Distinct orders." } },
    { "Order Lines",                   new[] { "01 Sales",            "#,0",                "Order lines (rows of Sales)." } },
    { "Avg Order Value",               new[] { "01 Sales",            "#,0",                   "Sales Amount / Orders." } },
    { "Avg Net Unit Price",            new[] { "01 Sales",            "#,0.00",                   "Sales Amount / Quantity." } },
    { "Freight",                       new[] { "01 Sales",            "#,0",                   "Freight allocated to lines by value." } },
    { "Freight % of Sales",            new[] { "01 Sales",            "0.0%",               "Freight / Sales Amount." } },
    { "Sales Amount by Ship Date",     new[] { "01 Sales",            "#,0",                   "Sales Amount using the inactive Ship Date relationship." } },

    { "Sales 3M Moving Avg",           new[] { "02 Time",             "#,0",                   "3-month moving average (WINDOW). Needs Year Month on the axis." } },
    { "Sales Running Total",           new[] { "02 Time",             "#,0",                   "Running total over the selected months (WINDOW)." } },
    { "Sales MoM %",                   new[] { "02 Time",             "+0.0%;-0.0%;0.0%",   "Month-over-month change (OFFSET)." } },
    { "Sales PY",                      new[] { "02 Time",             "#,0",                   "Prior-year sales via the Time Intelligence calculation group." } },
    { "Sales YoY Change",              new[] { "02 Time",             "#,0",                   "Like-for-like change vs prior year." } },
    { "Sales YoY %",                   new[] { "02 Time",             "+0.0%;-0.0%;0.0%",   "Like-for-like % change vs prior year." } },
    { "Sales YTD",                     new[] { "02 Time",             "#,0",                   "Calendar year-to-date sales." } },
    { "Sales PY YTD",                  new[] { "02 Time",             "#,0",                   "Prior-year YTD, up to the same day." } },

    { "Target Amount",                 new[] { "03 Targets",          "#,0",                   "Target; blank below month x category x employee grain." } },
    { "Target Variance",               new[] { "03 Targets",          "#,0",                   "Sales Amount - Target Amount." } },
    { "Target Attainment %",           new[] { "03 Targets",          "0.0%",               "Sales Amount / Target Amount." } },
    { "Target Attainment Status",      new[] { "03 Targets",          "",                   "Icon + text status (never colour alone)." } },

    { "Active Customers",              new[] { "04 Customers",        "#,0",                "Customers with at least one order in the period." } },
    { "Customer Count",                new[] { "04 Customers",        "#,0",                "Rows of the Customer dimension." } },
    { "New Customers",                 new[] { "04 Customers",        "#,0",                "Customers whose first-ever order is in the period." } },
    { "Returning Customers",           new[] { "04 Customers",        "#,0",                "Active - New." } },
    { "New Customer Sales %",          new[] { "04 Customers",        "0.0%",               "Share of sales from new customers." } },
    { "Sales per Customer",            new[] { "04 Customers",        "#,0",                   "Sales Amount / Active Customers." } },
    { "Cohort Customers",              new[] { "04 Customers",        "#,0",                "Customers in the acquisition cohort." } },
    { "Cohort Active Customers",       new[] { "04 Customers",        "#,0",                "Cohort customers active N months after first order." } },
    { "Cohort Retention %",            new[] { "04 Customers",        "0%",                 "Cohort Active / Cohort Customers." } },
    { "Customer Cumulative Share %",   new[] { "04 Customers",        "0.0%",               "Pareto curve." } },
    { "Top 20% Customers Sales Share", new[] { "04 Customers",        "0.0%",               "Share of sales from the top 20% of customers." } },

    { "Products Sold",                 new[] { "05 Products",         "#,0",                "Distinct products sold." } },
    { "Product Sales Rank",            new[] { "05 Products",         "#,0",                "RANK (dense) among selected products." } },
    { "Product Cumulative Share %",    new[] { "05 Products",         "0.0%",               "Pareto curve for products." } },
    { "ABC Class",                     new[] { "05 Products",         "",                   "A = top 80% of sales, B = next 15%, C = rest." } },
    { "Product Sales Rank (All Products)", new[] { "05 Products",   "#,0",                "Rank among all products, ignoring the product filter itself: for report-page tooltips." } },
    { "ABC Class (All Products)",      new[] { "05 Products",         "",                   "ABC class against all products, ignoring the product filter itself: for report-page tooltips." } },
    { "Sales (Top N + Others)",        new[] { "05 Products",         "#,0",                   "Top N products + one Others bar." } },
    { "Top N Sort Key",                new[] { "05 Products",         "#,0",                "Sort helper that keeps Others last." } },
    { "Top N Value",                   new[] { "",                    "0",                  "N chosen in the Top N slicer (default 10). Generated by the Top N numeric-range parameter, lives in 'Top N'." } },
    { "Basket Orders (Selected Product)", new[] { "05 Products",      "#,0",                "Orders containing the selected product." } },
    { "Basket Orders (Other Product)", new[] { "05 Products",         "#,0",                "Orders containing the basket product." } },
    { "Basket Orders (Both)",          new[] { "05 Products",         "#,0",                "Orders containing both." } },
    { "Basket Total Orders",           new[] { "05 Products",         "#,0",                "All orders in the period." } },
    { "Basket Confidence %",           new[] { "05 Products",         "0.0%",               "P(basket product | selected product)." } },
    { "Basket Lift",                   new[] { "05 Products",         "0.00",               "> 1 = bought together more than by chance." } },

    { "Population",                    new[] { "06 Markets",          "#,0",                "World Bank, latest year <= selected year." } },
    { "GDP (USD)",                     new[] { "06 Markets",          "$#,0,,,\"B\"",       "World Bank GDP (current US$), latest year <= selected year." } },
    { "GDP per Capita (USD)",          new[] { "06 Markets",          "$#,0",               "GDP / Population." } },
    { "Indicator Year Used",           new[] { "06 Markets",          "0",                  "Latest World Bank year used." } },
    { "Sales per 1M Population",       new[] { "06 Markets",          "#,0.0",              "Sales per million inhabitants." } },
    { "Sales Share %",                 new[] { "06 Markets",          "0.0%",               "Country share of selected sales." } },
    { "GDP Share %",                   new[] { "06 Markets",          "0.0%",               "Country share of selected GDP." } },
    { "Market Penetration Index",      new[] { "06 Markets",          "0.00",               "Sales share / GDP share (1 = proportional)." } },

    { "Sales (Org Hierarchy)",         new[] { "07 Sales Team",       "#,0",                   "Sales for the Level 1-3 matrix, hiding repeated rows." } },
    { "Employee Sales Rank",           new[] { "07 Sales Team",       "#,0",                "RANK (dense) among visible employees." } },
    { "Employee Rank (RANKX)",         new[] { "07 Sales Team",       "#,0",                "Same rank with RANKX." } },
    { "Team Members Visible",          new[] { "07 Sales Team",       "#,0",                "Employees visible under RLS." } },
    { "Attainment Bullet SVG",         new[] { "07 Sales Team",       "",                   "SVG bullet chart - Data category: Image URL." } },
    { "Employee Avatar SVG",           new[] { "07 Sales Team",       "",                   "SVG initials avatar - Data category: Image URL." } },

    { "Shipped Orders",                new[] { "08 Operations",       "#,0",                "Orders with a ship date." } },
    { "Late Orders",                   new[] { "08 Operations",       "#,0",                "Shipped after the required date." } },
    { "Open Orders",                   new[] { "08 Operations",       "#,0",                "Not shipped yet." } },
    { "On-Time Ship %",                new[] { "08 Operations",       "0.0%",               "On-time / shipped orders." } },
    { "Avg Days to Ship",              new[] { "08 Operations",       "0.0",                "Average order-to-ship days (order grain)." } },
    { "Avg Days Late",                 new[] { "08 Operations",       "0.0",                "Average delay of late orders." } },
    { "Freight per Order",             new[] { "08 Operations",       "#,0",                   "Freight / Orders." } },
    { "Orders in Ship Days Bucket",    new[] { "08 Operations",       "#,0",                "Dynamic segmentation by days to ship." } },

    { "COGS",                          new[] { "09 Profitability",    "#,0",                   "Standard cost of goods sold (OLS-secured)." } },
    { "Gross Margin",                  new[] { "09 Profitability",    "#,0",                   "Sales Amount - COGS." } },
    { "Gross Margin %",                new[] { "09 Profitability",    "0.0%",               "Gross Margin / Sales Amount." } },
    { "Contribution Margin",           new[] { "09 Profitability",    "#,0",                   "Gross Margin - Freight." } },
    { "Contribution Margin %",         new[] { "09 Profitability",    "0.0%",               "Contribution Margin / Sales Amount." } },
    { "GM % Without Discounts",        new[] { "09 Profitability",    "0.0%",               "Margin at list price." } },
    { "Negative Margin Lines",         new[] { "09 Profitability",    "#,0",                "Order lines sold below standard cost." } },
    { "P&L Value",                     new[] { "09 Profitability",    "#,0",                   "Value of the P&L line in context." } },
    { "P&L % of Net Sales",            new[] { "09 Profitability",    "0.0%",               "P&L line as % of net sales." } },
    { "PVM Volume Effect",             new[] { "09 Profitability",    "#,0",                   "(Q1 - Q0) x P0." } },
    { "PVM Price Effect",              new[] { "09 Profitability",    "#,0",                   "(P1 - P0) x Q1." } },
    { "PVM New Product Effect",        new[] { "09 Profitability",    "#,0",                   "Sales of products not sold last year." } },
    { "PVM Value",                     new[] { "09 Profitability",    "#,0",                   "Value of the PVM step in context." } },

    { "Selected Period Label",         new[] { "10 UI",               "",                   "e.g. Jan 2025 - Dec 2025, or Jan 2025 for a single month." } },
    { "Page Subtitle",                 new[] { "10 UI",               "",                   "Period and currency subtitle." } },
    { "Last Refresh Label",            new[] { "10 UI",               "",                   "Data refreshed ... UTC." } },
    { "Trend Chart Title",             new[] { "10 UI",               "",                   "Dynamic title for the field-parameter chart." } },
    { "Executive Narrative",           new[] { "10 UI",               "",                   "Generated summary sentence." } },
    { "Color YoY",                     new[] { "10 UI",               "",                   "Hex colour for conditional formatting." } },
    { "Color Attainment",              new[] { "10 UI",               "",                   "Hex colour for conditional formatting." } },
    { "Current User",                  new[] { "11 Security",         "",                   "USERPRINCIPALNAME()." } },
    { "Current Employee",              new[] { "11 Security",         "",                   "Employee mapped to the current user." } },
    { "Visible Employees",             new[] { "11 Security",         "",                   "Employees visible under RLS." } },
    { "Visible Markets",               new[] { "11 Security",         "",                   "Markets visible under RLS." } },
    { "Visible Sales Rows",            new[] { "11 Security",         "#,0",                "Sales rows visible under RLS." } },
};

int updated = 0;
var missing = new List<string>();
foreach (var m in Model.AllMeasures)
{
    string[] s;
    if (!spec.TryGetValue(m.Name, out s)) { missing.Add(m.Name); continue; }
    m.DisplayFolder = s[0];
    if (s[1] != "") m.FormatString = s[1];
    m.Description = s[2];
    updated++;
}

// Helper measures that report authors shouldn't drag into visuals
foreach (var name in new[] { "Target Amount (Base)", "FX Rate (Selected)" })
    if (Model.Tables["_Measures"].Measures.Contains(name)) Model.Tables["_Measures"].Measures[name].IsHidden = true;

Info(string.Format("Updated {0} measures. Not in spec: {1}", updated, missing.Count == 0 ? "none" : string.Join(", ", missing)));
