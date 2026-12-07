# Cross-compile kppmods for Kindle ARM (WSL Fedora).
# Usage: .\Build-Kindlehf.ps1 [-Target kindlehf] [-CoreOnly] [-Clean] [-SyncFromWindows]
param(
    [string]$Target = "kindlehf",
    [switch]$CoreOnly,
    [switch]$Clean,
    [switch]$SyncFromWindows
)
. "$PSScriptRoot\_common.ps1"

$pass = @("--target", $Target)
if ($CoreOnly) { $pass += "--core-only" }
if ($Clean) { $pass += "--clean" }
if ($SyncFromWindows) { $pass += "--sync-from-windows" }

Invoke-RepoBash 'scripts/build/build-kindlehf.sh' $pass
