<#
.SYNOPSIS
  Compila l'RTL con GHDL (VHDL-2008) e lancia i testbench self-checking.

.EXAMPLE
  .\sim\run.ps1                 # tutti i testbench
  .\sim\run.ps1 -Tb tb_nome     # un solo testbench
  .\sim\run.ps1 -Tb tb_nome -Wave  # salva anche sim\build\tb_nome.ghw (GTKWave)
#>
param(
  [string[]]$Tb,
  [switch]$Wave
)

$ErrorActionPreference = 'Stop'
$Root  = Split-Path -Parent $PSScriptRoot
$Build = Join-Path $PSScriptRoot 'build'
New-Item -ItemType Directory -Force $Build | Out-Null

# Ordine di compilazione: package prima, poi RTL, poi testbench.
$Sources = @(Get-Content (Join-Path $PSScriptRoot 'sources.f') |
  Where-Object { $_ -match '\S' -and $_ -notmatch '^\s*#' } |
  ForEach-Object { Join-Path $Root $_.Trim() })

$GhdlOpts = @('--std=08', "--workdir=$Build")

if (-not (Get-Command ghdl -ErrorAction SilentlyContinue)) {
  throw "ghdl non trovato nel PATH (installa con: winget install ghdl.ghdl.ucrt64.mcode)"
}

Write-Host "== Analisi ($($Sources.Count) file)"
& ghdl -a @GhdlOpts @Sources
if ($LASTEXITCODE -ne 0) { throw "Errore di analisi" }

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
  Write-Host "FALLITI: $($Failed -join ', ')" -ForegroundColor Red
  exit 1
}
Write-Host "Tutti i testbench passati ($($Tb.Count))." -ForegroundColor Green
