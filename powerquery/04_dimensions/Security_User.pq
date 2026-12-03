// Query name : Security User          Group: 04 Dimensions          Load: ON  (hide the table in the model)
// Maps sign-in names (UPN) to Northwind employees for DYNAMIC row-level security.
// Replace the domain with your own tenant's test accounts. For "View as" testing in Desktop
// the accounts do not even need to exist - any text works.
//
// Production upgrade: keep this list in a SharePoint list or an Entra ID group-driven table
// so HR/IT can maintain it without republishing the model.
let
    Domain = "yourtenant.onmicrosoft.com",
    Source = #table(
        type table [#"User Principal Name" = text, #"Employee ID" = Int64.Type],
        {
            {"nancy.davolio@" & Domain,    1},
            {"andrew.fuller@" & Domain,    2},
            {"janet.leverling@" & Domain,  3},
            {"margaret.peacock@" & Domain, 4},
            {"steven.buchanan@" & Domain,  5},
            {"michael.suyama@" & Domain,   6},
            {"robert.king@" & Domain,      7},
            {"laura.callahan@" & Domain,   8},
            {"anne.dodsworth@" & Domain,   9}
        }
    ),
    // LOOKUPVALUE in the RLS rule fails if a UPN appears twice -> enforce uniqueness here.
    Lowered = Table.TransformColumns(Source, {{"User Principal Name", Text.Lower, type text}}),
    Unique = Table.Distinct(Lowered, {"User Principal Name"})
in
    Unique
