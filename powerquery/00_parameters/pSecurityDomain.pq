// Query name : pSecurityDomain        Group: 00 Parameters          Load: n/a (parameter)
// Tenant domain of the test accounts used by the Security User table (dynamic RLS).
// Keep the placeholder in git; set the real value in the service:
// semantic model -> Settings -> M Parameters -> pSecurityDomain, then refresh.
"yourtenant.onmicrosoft.com" meta [IsParameterQuery = true, Type = "Text", IsParameterQueryRequired = true]
