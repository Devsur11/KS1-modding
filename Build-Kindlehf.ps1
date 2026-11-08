# Cross-compile kppmods for Kindle ARM (WSL Fedora).
# Usage: .\Build-Kindlehf.ps1 [-Target kindlehf] [-CoreOnly] [-Clean] [-SyncFromWindows]
param([string]$Target = "kindlehf", [switch]$CoreOnly, [switch]$Clean, [switch]$SyncFromWindows)
$args2 = @("--target", $Target)
if ($CoreOnly) { $args2 += "--core-only" }
if ($Clean) { $args2 += "--clean" }
if ($SyncFromWindows) { $args2 += "--sync-from-windows" }
wsl -d FedoraLinux-44 --exec bash /mnt/c/Users/<you>/Desktop/kindle-modding/build-kindlehf.sh @args2
