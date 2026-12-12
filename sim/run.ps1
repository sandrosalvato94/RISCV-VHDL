<#
.SYNOPSIS
  Compiles the RTL with GHDL (VHDL-2008) and runs the self-checking testbenches.

.EXAMPLE
  .\sim\run.ps1                 # all testbenches
  .\sim\run.ps1 -Tb tb_name     # a single testbench
  .\sim\run.ps1 -Tb tb_name -Wave  # also dump sim\build\tb_name.ghw (GTKWave)
#>
param(
  [string[]]$Tb,
  [switch]$Wave
)

$ErrorActionPreference = 'Stop'
$Root  = Split-Path -Parent $PSScriptRoot
$Build = Join-Path $PSScriptRoot 'build'
New-Item -ItemType Directory -Force $Build | Out-Null

# Compilation order: packages first, then RTL, then testbenches.
$Sources = @(Get-Content (Join-Path $PSScriptRoot 'sources.f') |
  Where-Object { $_ -match '\S' -and $_ -notmatch '^\s*#' } |
  ForEach-Object { Join-Path $Root $_.Trim() })

$GhdlOpts = @('--std=08', "--workdir=$Build")

if (-not (Get-Command ghdl -ErrorAction SilentlyContinue)) {
  throw "ghdl not found in PATH (install with: winget install ghdl.ghdl.ucrt64.mcode)"
}

Write-Host "== Analysis ($($Sources.Count) files)"
& ghdl -a @GhdlOpts @Sources
if ($LASTEXITCODE -ne 0) { throw "Analysis failed" }

if (-not $Tb) {
  $Tb = @(Get-ChildItem (Join-Path $Root 'tb') -Recurse -Filter 'tb_*.vhd' |
    ForEach-Object { $_.BaseName })
}

$Failed = @()
foreach ($t in $Tb) {
  Write-Host "== $t"
  $RunOpts = @('--assert-level=error', '--ieee-asserts=disable-at-0')
  if ($Wave) { $RunOpts += "--wave=$(Join-Path $Build "$t.ghw")" }
  & ghdl --elab-run @GhdlOpts $t @RunOpts
  if ($LASTEXITCODE -ne 0) { $Failed += $t }
}

Write-Host ''
if ($Failed.Count -gt 0) {
  Write-Host "FAILED: $($Failed -join ', ')" -ForegroundColor Red
  exit 1
}
Write-Host "All testbenches passed ($($Tb.Count))." -ForegroundColor Green
