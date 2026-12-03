<#
.SYNOPSIS
    Checks, from the Windows VM, that every public data source used by the report is reachable.

.DESCRIPTION
    Run this before opening Power BI Desktop (Phase 0). It calls each endpoint exactly the way
    Power Query will, prints the HTTP status and a small sample, and tells you what to fix.
    The World Bank API can take 30-80 s for an uncached request; the timeout is 120 s per call.
    Works in Windows PowerShell 5.1 and PowerShell 7.

.PARAMETER RepoRawBaseUrl
    Raw URL of the /data folder of your GitHub repo, e.g.
    https://raw.githubusercontent.com/<github-user>/<repo-name>/main/data/

.EXAMPLE
    .\scripts\Test-PublicApis.ps1 -RepoRawBaseUrl "https://raw.githubusercontent.com/jane-doe/powerbi-portfolio/main/data/"
#>
[CmdletBinding()]
param(
    [string] $RepoRawBaseUrl = ""
)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$checks = @(
    @{ Name = "Northwind OData (Orders)";   Url = "https://services.odata.org/V4/Northwind/Northwind.svc/Orders?`$top=1&`$select=OrderID,OrderDate" },
    @{ Name = "World Bank countries";       Url = "https://api.worldbank.org/v2/country?format=json&per_page=1" },
    @{ Name = "World Bank indicator page";  Url = "https://api.worldbank.org/v2/country/all/indicator/SP.POP.TOTL?format=json&date=2024:2024&per_page=1&page=1" },
    @{ Name = "Frankfurter FX (ECB)";       Url = "https://api.frankfurter.dev/v1/2024-07-01..2024-07-05?base=USD&symbols=EUR,GBP" },
    @{ Name = "flagcdn image";              Url = "https://flagcdn.com/w80/de.png" }
)
if ($RepoRawBaseUrl) {
    $base = $RepoRawBaseUrl.TrimEnd("/") + "/"
    $checks += @{ Name = "GitHub: product_costs.csv"; Url = $base + "product_costs.csv" }
    $checks += @{ Name = "GitHub: sales_targets.csv"; Url = $base + "sales_targets.csv" }
} else {
    Write-Host "Tip: pass -RepoRawBaseUrl to also test the two CSV files on GitHub." -ForegroundColor Yellow
}

$failed = 0
foreach ($check in $checks) {
    try {
        $response = Invoke-WebRequest -Uri $check.Url -UseBasicParsing -TimeoutSec 120
        $sample = if ($response.Headers["Content-Type"] -like "image/*") { "<image $($response.RawContentLength) bytes>" }
                  else { ($response.Content -replace "\s+", " ").Substring(0, [Math]::Min(90, $response.Content.Length)) }
        Write-Host ("[ OK ] {0,-28} {1}  {2}" -f $check.Name, $response.StatusCode, $sample) -ForegroundColor Green
    } catch {
        $failed++
        Write-Host ("[FAIL] {0,-28} {1}" -f $check.Name, $_.Exception.Message) -ForegroundColor Red
    }
}

if ($failed -gt 0) {
    Write-Host "`n$failed check(s) failed. Typical causes: proxy/firewall on the VM, a typo in the GitHub URL," -ForegroundColor Red
    Write-Host "or the repo is private (raw.githubusercontent.com needs a PUBLIC repo for anonymous access)." -ForegroundColor Red
    exit 1
}
Write-Host "`nAll sources reachable - you're ready for Phase 1." -ForegroundColor Green
