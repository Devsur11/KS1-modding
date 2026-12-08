# Deploy a freshly built ARM payload to the Kindle over SSH.
# Connection settings come from .env unless overridden by parameters.
# Usage: .\Kindle-Deploy.ps1 [-KindleHost H] [-Port P] [-User U] [-Target T] [-SkipBackup] [-Key PATH]
param(
    [string]$KindleHost = "",
    [int]$Port = 0,
    [string]$User = "",
    [string]$Target = "kindlehf",
    [switch]$SkipBackup,
    [string]$Key = ""
)
. "$PSScriptRoot\_common.ps1"

$pass = @("--target", $Target)
if ($KindleHost) { $pass += @("--host", $KindleHost) }
if ($Port -gt 0) { $pass += @("--port", "$Port") }
if ($User) { $pass += @("--user", $User) }
if ($Key) { $pass += @("--key", (Resolve-KeyPath $Key)) }
if ($SkipBackup) { $pass += "--skip-backup" }

Invoke-RepoBash 'scripts/device/kindle-deploy.sh' $pass
