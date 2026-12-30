# dsh-run installer for DeepSeek Harness (Windows PowerShell 5.1+)
# ASCII only on purpose: avoids CP936/UTF-8 BOM parser issues.
# Zero-dependency: copies the plugin into the DSH home and profile node_modules directly.
param(
  [string]$ProfileName = 'desktop',
  [string]$DshHome = $env:DSH_HOME,
  [switch]$Force,
  [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$PluginName = 'dsh-run'
$SourceRoot = $PSScriptRoot
function Fail([string]$msg) { Write-Host ('ERROR: ' + $msg) -ForegroundColor Red; exit 1 }
function Log([string]$msg) { Write-Host ('[dsh-run] ' + $msg) }

$pkgFile = Join-Path $SourceRoot 'package.json'
if (-not (Test-Path -LiteralPath $pkgFile)) { Fail 'package.json not found. Run this script from the extracted dsh-run repository.' }
$pkg = Get-Content -LiteralPath $pkgFile -Raw -Encoding UTF8 | ConvertFrom-Json
if ($pkg.name -ne $PluginName) { Fail ("package.json name is not dsh-run (found: " + $pkg.name + ")") }
if (-not (Test-Path -LiteralPath (Join-Path $SourceRoot 'lib\index.js'))) { Fail 'lib/index.js not found in this repository.' }

if (-not $DshHome) {
  $candidate = Join-Path $env:USERPROFILE '.dsh'
  if (Test-Path -LiteralPath $candidate) { $DshHome = $candidate }
}
if (-not $DshHome -or -not (Test-Path -LiteralPath $DshHome)) { Fail 'DSH home not found. Start DeepSeek Harness once first, or pass -DshHome.' }

$profileDir = Join-Path (Join-Path $DshHome 'profiles') $ProfileName
$profilePkg = Join-Path $profileDir 'package.json'
if (-not (Test-Path -LiteralPath $profilePkg)) { Fail ("Profile not found: " + $profileDir + ". Start DSH once first or pass -ProfileName.") }

$running = @(Get-Process -Name 'DeepSeek Harness' -ErrorAction SilentlyContinue)
if ($running.Count -gt 0 -and -not $Force -and -not $DryRun) { Fail 'DeepSeek Harness is running. Quit it completely (tray icon too) and run again, or pass -Force.' }

$pluginsDir = Join-Path $DshHome 'plugins'
$pluginDir = Join-Path $pluginsDir $PluginName
$nodeModules = Join-Path $profileDir 'node_modules'
$nmPluginDir = Join-Path $nodeModules $PluginName
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$backupDir = Join-Path (Join-Path $DshHome 'backup') ('dsh-run-install-' + $stamp)

function Copy-PluginTree([string]$Src, [string]$Dst) {
  if (Test-Path -LiteralPath $Dst) { Remove-Item -LiteralPath $Dst -Recurse -Force }
  New-Item -ItemType Directory -Force -Path $Dst | Out-Null
  Get-ChildItem -LiteralPath $Src -Force | Where-Object {
    $_.Name -ne '.git' -and $_.Name -ne 'node_modules' -and $_.Name -notlike '*.bak'
  } | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $Dst -Recurse -Force
  }
}

if ($DryRun) {
  Log ('Dry run: source  = ' + $SourceRoot)
  Log ('Dry run: plugin  -> ' + $pluginDir)
  Log ('Dry run: linked  -> ' + $nmPluginDir)
  Log ('Dry run: profile = ' + $profilePkg)
  Log ('Dry run: backup  -> ' + $backupDir)
  exit 0
}

# ---- backup profile state ----
New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
Copy-Item -LiteralPath $profilePkg -Destination (Join-Path $backupDir 'package.json.bak') -Force
$hadPluginDir = Test-Path -LiteralPath $pluginDir
if ($hadPluginDir) { Copy-Item -LiteralPath $pluginDir -Destination (Join-Path $backupDir 'plugin-dir') -Recurse -Force }
$hadNmDir = Test-Path -LiteralPath $nmPluginDir
if ($hadNmDir) { Copy-Item -LiteralPath $nmPluginDir -Destination (Join-Path $backupDir 'node_modules-dsh-run') -Recurse -Force }
Log ('Backup written to ' + $backupDir)

$origPkgText = Get-Content -LiteralPath $profilePkg -Raw -Encoding UTF8
try {
  # ---- 1. plugin source ----
  if (-not (Test-Path -LiteralPath $pluginsDir)) { New-Item -ItemType Directory -Force -Path $pluginsDir | Out-Null }
  Copy-PluginTree $SourceRoot $pluginDir
  Log ('Plugin copied to ' + $pluginDir)

  # ---- 2. profile node_modules (zero-dependency fallback; no pnpm needed) ----
  if (-not (Test-Path -LiteralPath $nodeModules)) { New-Item -ItemType Directory -Force -Path $nodeModules | Out-Null }
  Copy-PluginTree $SourceRoot $nmPluginDir
  Log ('Plugin copied to ' + $nmPluginDir)

  # ---- 3. profile package.json ----
  $j = $origPkgText | ConvertFrom-Json
  if ($null -eq $j.dependencies) { $j | Add-Member -MemberType NoteProperty -Name dependencies -Value ([pscustomobject]@{}) -Force }
  $j.dependencies | Add-Member -MemberType NoteProperty -Name $PluginName -Value 'file:../../plugins/dsh-run' -Force
  if ($null -eq $j.dsh) { $j | Add-Member -MemberType NoteProperty -Name dsh -Value ([pscustomobject]@{}) -Force }
  if ($null -eq $j.dsh.profile) { $j.dsh | Add-Member -MemberType NoteProperty -Name profile -Value ([pscustomobject]@{}) -Force }
  $bundles = @()
  if ($null -ne $j.dsh.profile.bundles) { $bundles = @($j.dsh.profile.bundles) }
  if ($bundles -notcontains $PluginName) { $bundles = @($bundles) + $PluginName }
  $j.dsh.profile | Add-Member -MemberType NoteProperty -Name bundles -Value $bundles -Force
  $json = $j | ConvertTo-Json -Depth 100
  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($profilePkg, $json, $utf8NoBom)
  Log 'profile package.json updated (dependency + bundles)'

  $conflicts = @()
  foreach ($key in @('dsh-purge')) {
    if ($j.dependencies.PSObject.Properties.Name -contains $key) { $conflicts += ('dependency ' + $key) }
    if (@($j.dsh.profile.bundles) -contains $key) { $conflicts += ('bundle ' + $key) }
  }
  if ($conflicts.Count -gt 0) {
    Write-Host ('[dsh-run] WARNING: another legacy/conflicting plugin is present in this profile: ' + ($conflicts -join ', ')) -ForegroundColor Yellow
    Write-Host '[dsh-run] Disable or remove it before starting DSH, otherwise both may fight over the same host files.' -ForegroundColor Yellow
  }
  Log ('Installed ' + $pkg.name + ' ' + $pkg.version + ' into profile "' + $ProfileName + '".')
  Log 'Next: start DeepSeek Harness, open dsh-run -> Clean -> Apply, then restart DSH again.'
} catch {
  Write-Host ('ERROR: installation failed: ' + $_.Exception.Message) -ForegroundColor Red
  Write-Host '[dsh-run] Rolling back profile package.json and plugin directories...' -ForegroundColor Yellow
  try { [System.IO.File]::WriteAllText($profilePkg, $origPkgText, (New-Object System.Text.UTF8Encoding($false))) } catch {}
  try { if (Test-Path -LiteralPath $pluginDir) { Remove-Item -LiteralPath $pluginDir -Recurse -Force } } catch {}
  try { if (Test-Path -LiteralPath $nmPluginDir) { Remove-Item -LiteralPath $nmPluginDir -Recurse -Force } } catch {}
  try { if ($hadPluginDir) { Copy-Item -LiteralPath (Join-Path $backupDir 'plugin-dir') -Destination $pluginDir -Recurse -Force } } catch {}
  try { if ($hadNmDir) { Copy-Item -LiteralPath (Join-Path $backupDir 'node_modules-dsh-run') -Destination $nmPluginDir -Recurse -Force } } catch {}
  Write-Host ('Backup kept at ' + $backupDir) -ForegroundColor Yellow
  exit 1
}
