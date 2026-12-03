// Query name : pWorldBankPageSize     Group: 00 Parameters          Load: n/a (parameter)
// Rows per API page. Kept small on purpose so the pagination loop (List.Generate) really runs:
// ~2,900 rows per indicator / 500 = 6 pages.
500 meta [IsParameterQuery = true, Type = "Number", IsParameterQueryRequired = true]
