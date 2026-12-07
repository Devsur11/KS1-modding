# Backup Kindle kppmods files to .\backups over SSH.
# Usage: .\Kindle-Backup.ps1 [-KindleHost <kindle-ip>] [-Port 2222] [-User root] [-Key <path>]
param(
    [string]$KindleHost = "<kindle-ip>",
    [int]$Port = 2222,
    [string]$User = "root",
    [string]$Key = (Join-Path $env:USERPROFILE '.ssh\id_ed25519_kindle')
)
. "$PSScriptRoot\_common.ps1"

$wslKey = $Key
if (Test-Path -LiteralPath $Key) { $wslKey = Convert-WindowsPathToWsl $Key }

Invoke-RepoBash 'scripts/device/kindle-backup.sh' @(
    "--host", $KindleHost, "--port", "$Port", "--user", $User, "--key", $wslKey
)
