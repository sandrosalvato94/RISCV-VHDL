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

# sources.f lists files in compilation order, one per line: "<library> <path>".
# Every library is stored in sim/build; -P makes them visible to each other.
$Sources = @(Get-Content (Join-Path $PSScriptRoot 'sources.f') |
  Where-Object { $_ -match '\S' -and $_ -notmatch '^\s*#' } |
  ForEach-Object {
    $Fields = -split $_
    if ($Fields.Count -ne 2) { throw "sources.f: expected '<library> <path>', got '$_'" }
    [pscustomobject]@{ Lib = $Fields[0]; Path = Join-Path $Root $Fields[1] }
  })

$GhdlOpts = @('--std=08', "--workdir=$Build", "-P$Build")

if (-not (Get-Command ghdl -ErrorAction SilentlyContinue)) {
  throw "ghdl not found in PATH (install with: winget install ghdl.ghdl.ucrt64.mcode)"
}

Write-Host "== Analysis ($($Sources.Count) files)"
foreach ($s in $Sources) {
  & ghdl -a @GhdlOpts "--work=$($s.Lib)" $s.Path
  if ($LASTEXITCODE -ne 0) { throw "Analysis failed: $($s.Path)" }
}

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
