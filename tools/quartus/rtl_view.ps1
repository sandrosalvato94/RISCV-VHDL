<#
.SYNOPSIS
  Creates a Quartus II project for one RTL entity, runs Analysis & Elaboration
  and opens it in the Quartus GUI, ready for Tools > Netlist Viewers > RTL Viewer.

.DESCRIPTION
  The RTL sources and their VHDL libraries are read from sim/sources.f (lines
  under tb/ are skipped), so the project always matches the simulation.
  The project is generated in sim/build/quartus/<Top>[_N<N>]/ (not versioned).
  Quartus is located through QUARTUS_ROOTDIR (set by the Quartus installer)
  or the -QuartusRoot parameter. The device only matters to Quartus, not to
  the RTL view: any Cyclone IV E part will do.

.EXAMPLE
  .\tools\quartus\rtl_view.ps1 -Top nand_n -N 5
  .\tools\quartus\rtl_view.ps1 -Top xor_n -N 12 -NoGui   # elaborate only
#>
param(
  [Parameter(Mandatory)] [string]$Top,
  [int]$N = 0,                       # value of generic N; 0 = leave the default
  [string]$QuartusRoot = $env:QUARTUS_ROOTDIR,
  [string]$Device = 'EP4CE22F17C6',  # Cyclone IV E (DE0-Nano)
  [switch]$NoGui
)

$ErrorActionPreference = 'Stop'
$Root = Resolve-Path (Join-Path $PSScriptRoot '..\..')

if (-not $QuartusRoot) {
  throw 'Quartus not found: set QUARTUS_ROOTDIR or pass -QuartusRoot (e.g. D:\Quartus\quartus).'
}
$Bin = Join-Path $QuartusRoot 'bin64'
if (-not (Test-Path (Join-Path $Bin 'quartus_map.exe'))) { $Bin = Join-Path $QuartusRoot 'bin' }
foreach ($exe in 'quartus_sh.exe', 'quartus_map.exe', 'quartus.exe') {
  if (-not (Test-Path (Join-Path $Bin $exe))) { throw "$exe not found in $Bin" }
}

# RTL sources from sim/sources.f: "<library> <path>", testbenches excluded.
$Sources = @(Get-Content (Join-Path $Root 'sim\sources.f') |
  Where-Object { $_ -match '\S' -and $_ -notmatch '^\s*#' } |
  ForEach-Object { , (-split $_) } |
  Where-Object { $_[1] -notmatch '^tb/' })

$Name = if ($N -gt 0) { "${Top}_N$N" } else { $Top }
$ProjDir = Join-Path $Root "sim\build\quartus\$Name"
if (Test-Path $ProjDir) { Remove-Item -Recurse -Force $ProjDir }
New-Item -ItemType Directory -Force $ProjDir | Out-Null

$Tcl = @(
  "project_new $Name -overwrite"
  'set_global_assignment -name FAMILY "Cyclone IV E"'
  "set_global_assignment -name DEVICE $Device"
  'set_global_assignment -name VHDL_INPUT_VERSION VHDL_2008'
  "set_global_assignment -name TOP_LEVEL_ENTITY $Top"
)
foreach ($s in $Sources) {
  $Path = (Join-Path $Root $s[1]) -replace '\\', '/'
  $Tcl += "set_global_assignment -name VHDL_FILE {$Path} -library $($s[0])"
}
if ($N -gt 0) { $Tcl += "set_parameter -name N $N" }
$Tcl += 'project_close'
$Tcl | Set-Content (Join-Path $ProjDir 'create.tcl') -Encoding ascii

Push-Location $ProjDir
try {
  Write-Host "== Creating Quartus project $Name"
  & (Join-Path $Bin 'quartus_sh.exe') -t create.tcl | Out-Null
  if ($LASTEXITCODE -ne 0) { throw 'quartus_sh failed (see create.tcl)' }

  Write-Host '== Analysis & Elaboration'
  $Log = & (Join-Path $Bin 'quartus_map.exe') $Name --analysis_and_elaboration 2>&1
  $Log | Set-Content 'analysis.log'
  $Log | Select-String -Pattern '^(Error|Critical Warning) \(' | ForEach-Object { Write-Host $_ -ForegroundColor Red }
  $Summary = $Log | Select-String -Pattern 'Analysis & Elaboration was' | Select-Object -First 1
  Write-Host ($Summary -replace '^\s*Info:\s*', '')
  if ($LASTEXITCODE -ne 0) { throw "Analysis & Elaboration failed, see $ProjDir\analysis.log" }
}
finally {
  Pop-Location
}

if (-not $NoGui) {
  Write-Host '== Opening Quartus: Tools > Netlist Viewers > RTL Viewer'
  Start-Process (Join-Path $Bin 'quartus.exe') -ArgumentList "`"$(Join-Path $ProjDir "$Name.qpf")`""
}
