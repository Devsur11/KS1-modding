# Backup Kindle kppmods files to .\backups over SSH.
# Connection settings come from .env unless overridden by parameters.
# Usage: .\Kindle-Backup.ps1 [-KindleHost H] [-Port P] [-User U] [-Key PATH]
param(
    [string]$KindleHost = "",
    [int]$Port = 0,
    [string]$User = "",
    [string]$Key = ""
)
. "$PSScriptRoot\_common.ps1"

$pass = @()
if ($KindleHost) { $pass += @("--host", $KindleHost) }
if ($Port -gt 0) { $pass += @("--port", "$Port") }
if ($User) { $pass += @("--user", $User) }
if ($Key) { $pass += @("--key", (Resolve-KeyPath $Key)) }

Invoke-RepoBash 'scripts/device/kindle-backup.sh' $pass
