# Installs the locally built mod into Windhawk, replacing whatever build is registered
# under the same mod id and keeping the mod's settings. Build it with build.ps1 first.
#
# Needs an elevated shell: Windhawk's registry key and its ProgramData folders are
# writable by administrators only.
#
#   powershell -ExecutionPolicy Bypass -File .\install.ps1
#
# -Repo sets the project folder, by default the one holding this script, so the mod can
# be installed from wherever the project lives. -Logging 1 turns on Windhawk's logging
# for the mod, whose output Wh_Log writes to the debug output (DebugView shows it).
param([string]$Repo = $PSScriptRoot, [int]$Logging = 0)
$ErrorActionPreference = 'Stop'

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not (New-Object Security.Principal.WindowsPrincipal $identity).IsInRole(
        [Security.Principal.WindowsBuiltinRole]::Administrator)) {
    throw 'Run this from an elevated shell: Windhawk''s registry key is admin-only.'
}

$id   = 'taskbar-per-monitor-alignment'
$src  = Join-Path $Repo "$id.wh.cpp"
$dll  = Join-Path $Repo "build\$id.dll"
$data = 'C:\ProgramData\Windhawk'

if (-not (Test-Path -LiteralPath $src)) { throw "Mod source not found: $src" }
if (-not (Test-Path -LiteralPath $dll)) { throw "Not built yet, run build.ps1 first: $dll" }

# The version comes from the mod's own header, so the registry matches the source.
$version = (Select-String -LiteralPath $src -Pattern '^// @version\s+(\S+)').Matches[0].Groups[1].Value
if (-not $version) { throw "No @version in $src" }

$library = "${id}_${version}_$(Get-Random -Minimum 100000 -Maximum 999999).dll"
Copy-Item -LiteralPath $dll -Destination "$data\Engine\Mods\64\$library" -Force
Copy-Item -LiteralPath $src -Destination "$data\ModsSource\$id.wh.cpp" -Force

$key = "HKLM:\SOFTWARE\Windhawk\Engine\Mods\$id"
$previous = (Get-ItemProperty -Path $key -Name LibraryFileName -ErrorAction SilentlyContinue).LibraryFileName
# Never -Force an existing registry key: that recreates it and drops the mod's settings.
if (-not (Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
if (-not (Test-Path "$key\Settings")) { New-Item -Path "$key\Settings" -Force | Out-Null }
Set-ItemProperty -Path $key -Name LibraryFileName -Value $library
Set-ItemProperty -Path $key -Name Include -Value 'explorer.exe'
Set-ItemProperty -Path $key -Name Exclude -Value ''
Set-ItemProperty -Path $key -Name Architecture -Value 'x86-64'
Set-ItemProperty -Path $key -Name Version -Value $version
New-ItemProperty -Path $key -Name Disabled -Value 0 -PropertyType DWord -Force | Out-Null
New-ItemProperty -Path $key -Name LoggingEnabled -Value $Logging -PropertyType DWord -Force | Out-Null
# Windhawk's engine watches this value: bumping it makes it pick the new library up.
New-ItemProperty -Path $key -Name SettingsChangeTime `
    -Value ([int][DateTimeOffset]::UtcNow.ToUnixTimeSeconds()) -PropertyType DWord -Force | Out-Null

Write-Host "Installed $id $version as $library (was ${previous})."
Write-Host 'Taskbars that do not change: restart Windows Explorer once.'
