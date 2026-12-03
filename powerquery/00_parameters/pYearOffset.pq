// Query name : pYearOffset            Group: 00 Parameters          Load: n/a (parameter)
// Northwind orders are dated 1996-1998. Adding 28 years moves them to 2024-2026.
// 28 is deliberate: the Gregorian calendar repeats every 28 years (between 1901 and 2099),
// so weekdays AND leap days stay aligned (1996-02-29 -> 2024-02-29, Thursday stays Thursday).
28 meta [IsParameterQuery = true, Type = "Number", IsParameterQueryRequired = true]
