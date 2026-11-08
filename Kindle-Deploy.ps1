# Deploy freshly built ARM payload to Kindle over SSH (auto-backs up first).
# Hardcoded to the working connection: key ~/.ssh/id_ed25519_kindle, port 2222.
# Usage: .\Kindle-Deploy.ps1 [-KindleHost <kindle-ip>] [-Port 2222] [-Target kindlehf] [-SkipBackup]
param([string]$KindleHost = "<kindle-ip>", [int]$Port = 2222, [string]$Target = "kindlehf", [switch]$SkipBackup, [string]$Key = (Join-Path $env:USERPROFILE '.ssh\id_ed25519_kindle'))
$wslKey = "/mnt/c/Users/<you>/.ssh/id_ed25519_kindle"
if ($Key -ne (Join-Path $env:USERPROFILE '.ssh\id_ed25519_kindle')) {
  $wslKey = $Key -replace '^C:', '/mnt/c' -replace '\\', '/'
}
$extra = @("--host", $KindleHost, "--port", "$Port", "--target", $Target, "--key", $wslKey)
if ($SkipBackup) { $extra += "--skip-backup" }
wsl -d FedoraLinux-44 --exec bash /mnt/c/Users/<you>/Desktop/kindle-modding/kindle-deploy.sh @extra
