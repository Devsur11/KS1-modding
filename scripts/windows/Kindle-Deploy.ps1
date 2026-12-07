# Deploy a freshly built ARM payload to the Kindle over SSH (auto-backs up first).
# Usage: .\Kindle-Deploy.ps1 [-KindleHost <kindle-ip>] [-Port 2222] [-Target kindlehf] [-SkipBackup] [-Key <path>]
param(
    [string]$KindleHost = "<kindle-ip>",
    [int]$Port = 2222,
    [string]$User = "root",
    [string]$Target = "kindlehf",
    [switch]$SkipBackup,
    [string]$Key = (Join-Path $env:USERPROFILE '.ssh\id_ed25519_kindle')
)
. "$PSScriptRoot\_common.ps1"

$wslKey = $Key
if (Test-Path -LiteralPath $Key) { $wslKey = Convert-WindowsPathToWsl $Key }

$pass = @(
    "--host", $KindleHost, "--port", "$Port", "--user", $User,
    "--target", $Target, "--key", $wslKey
)
if ($SkipBackup) { $pass += "--skip-backup" }

Invoke-RepoBash 'scripts/device/kindle-deploy.sh' $pass
