# dsh-run uninstaller for DeepSeek Harness (Windows PowerShell 5.1+)
# ASCII only on purpose. Reverts profile package.json and moves plugin copies to a backup folder.
param(
  [string]$ProfileName = 'desktop',
  [string]$DshHome = $env:DSH_HOME,
  [switch]$Force,
  [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$PluginName = 'dsh-run'
function Fail([string]$msg) { Write-Host ('ERROR: ' + $msg) -ForegroundColor Red; exit 1 }
function Log([string]$msg) { Write-Host ('[dsh-run] ' + $msg) }

if (-not $DshHome) {
  $candidate = Join-Path $env:USERPROFILE '.dsh'
  if (Test-Path -LiteralPath $candidate) { $DshHome = $candidate }
}
if (-not $DshHome -or -not (Test-Path -LiteralPath $DshHome)) { Fail 'DSH home not found. Pass -DshHome.' }
$profileDir = Join-Path (Join-Path $DshHome 'profiles') $ProfileName
$profilePkg = Join-Path $profileDir 'package.json'
if (-not (Test-Path -LiteralPath $profilePkg)) { Fail ("Profile not found: " + $profileDir) }

$running = @(Get-Process -Name 'DeepSeek Harness' -ErrorAction SilentlyContinue)
if ($running.Count -gt 0 -and -not $Force -and -not $DryRun) { Fail 'DeepSeek Harness is running. Quit it completely (tray icon too) and run again, or pass -Force.' }

$pluginDir = Join-Path (Join-Path $DshHome 'plugins') $PluginName
$nmPluginDir = Join-Path (Join-Path $profileDir 'node_modules') $PluginName
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$backupDir = Join-Path (Join-Path $DshHome 'backup') ('dsh-run-uninstall-' + $stamp)

if ($DryRun) {
  Log ('Dry run: would remove dependency/bundle "' + $PluginName + '" from ' + $profilePkg)
  Log ('Dry run: would move ' + $pluginDir + ' to ' + $backupDir)
  Log ('Dry run: would move ' + $nmPluginDir + ' to ' + $backupDir)
  exit 0
}

New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
Copy-Item -LiteralPath $profilePkg -Destination (Join-Path $backupDir 'package.json.bak') -Force

# 1. update profile package.json
$orig = Get-Content -LiteralPath $profilePkg -Raw -Encoding UTF8
try {
  $j = $orig | ConvertFrom-Json
  if ($null -ne $j.dependencies -and ($j.dependencies.PSObject.Properties.Name -contains $PluginName)) {
    $j.dependencies.PSObject.Properties.Remove($PluginName)
  }
  if ($null -ne $j.dsh -and $null -ne $j.dsh.profile -and $null -ne $j.dsh.profile.bundles) {
    $j.dsh.profile.bundles = @($j.dsh.profile.bundles | Where-Object { $_ -ne $PluginName })
  }
  $json = $j | ConvertTo-Json -Depth 100
  [System.IO.File]::WriteAllText($profilePkg, $json, (New-Object System.Text.UTF8Encoding($false)))
  Log 'profile package.json updated (dependency + bundle removed)'
} catch {
  [System.IO.File]::WriteAllText($profilePkg, $orig, (New-Object System.Text.UTF8Encoding($false)))
  Fail ('Failed to update profile package.json: ' + $_.Exception.Message)
}

# 2. move plugin copies out of active paths (recoverable)
if (Test-Path -LiteralPath $pluginDir) {
  try { Move-Item -LiteralPath $pluginDir -Destination (Join-Path $backupDir 'plugins-dsh-run') -Force; Log ('Moved plugin dir to ' + $backupDir) }
  catch { Write-Host ('WARNING: could not move plugin dir: ' + $_.Exception.Message) -ForegroundColor Yellow }
}
if (Test-Path -LiteralPath $nmPluginDir) {
  try { Move-Item -LiteralPath $nmPluginDir -Destination (Join-Path $backupDir 'node_modules-dsh-run') -Force; Log ('Moved node_modules copy to ' + $backupDir) }
  catch { Write-Host ('WARNING: could not move node_modules copy: ' + $_.Exception.Message) -ForegroundColor Yellow }
}

Log ('Uninstalled ' + $PluginName + ' from profile "' + $ProfileName + '".')
Log 'Host patches already written into DSH are NOT reverted by this script. Run Restore in the dsh-run panel before uninstalling if you need a pristine host.'
Log ('Plugin data directory under DshHome is left untouched. Backup: ' + $backupDir)
