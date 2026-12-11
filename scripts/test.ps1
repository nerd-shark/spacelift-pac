# Runs the same checks as CI: opa check --strict, opa test per policy, and
# terraform fmt/validate. Usage: ./scripts/test.ps1 [-Opa path\to\opa.exe]
param([string]$Opa = 'opa')

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$failed = 0

$policies = Get-ChildItem policies -Recurse -Filter *.rego | Where-Object { $_.Name -notlike '*_test.rego' } | Sort-Object FullName
foreach ($policy in $policies) {
    $test = $policy.FullName -replace '\.rego$', '_test.rego'
    $name = Resolve-Path -Relative $policy.FullName
    & $Opa check --strict $policy.FullName
    if ($LASTEXITCODE -ne 0) { $failed++; continue }
    if (-not (Test-Path $test)) { Write-Host "$name has no test file"; $failed++; continue }
    $out = & $Opa test $policy.FullName $test testdata 2>&1
    Write-Host "$name  $($out | Select-Object -Last 1)"
    if ($LASTEXITCODE -ne 0) { $out | Write-Host; $failed++ }
}

& terraform fmt -check -recursive
if ($LASTEXITCODE -ne 0) { Write-Host 'terraform fmt found unformatted files'; $failed++ }

foreach ($dir in 'spacelift', 'examples/terraform-aws') {
    Push-Location $dir
    & terraform init -backend=false -input=false | Out-Null
    & terraform validate
    if ($LASTEXITCODE -ne 0) { $failed++ }
    Pop-Location
}

if ($failed -gt 0) { Write-Host "$failed check(s) failed"; exit 1 }
Write-Host 'All checks passed'
