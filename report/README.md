# report/

Save the Power BI **project** here (Phase 1 of the guide):

*File → Save as → Save as type: **Power BI project files (\*.pbip)*** → `report/NorthwindCommercialAnalytics.pbip`

Power BI Desktop then writes:

```
report/
├── NorthwindCommercialAnalytics.pbip                 ← open this file
├── NorthwindCommercialAnalytics.Report/              ← report definition (PBIR, JSON)
└── NorthwindCommercialAnalytics.SemanticModel/       ← model definition (TMDL text)
    └── definition/
        ├── tables/*.tmdl                             ← every table, column, measure (+ M partitions)
        ├── roles/*.tmdl                              ← RLS/OLS roles
        ├── relationships.tmdl
        └── expressions.tmdl                          ← parameters / shared queries
```

All of it is text, so every change to a measure, query or role shows up as a readable git diff.
That diff history is a strong portfolio signal. The local cache (`.pbi/cache.abf`) and
`localSettings.json` are excluded by the root `.gitignore`.
