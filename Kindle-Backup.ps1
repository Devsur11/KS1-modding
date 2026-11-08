# Backup Kindle kppmods files to .\backups over SSH.
# Hardcoded to the working connection: key ~/.ssh/id_ed25519_kindle, port 2222.
# Usage: .\Kindle-Backup.ps1 [-KindleHost <kindle-ip>] [-Port 2222] [-Key (Join-Path $env:USERPROFILE '.ssh\id_ed25519_kindle')]
param([string]$KindleHost = "<kindle-ip>", [int]$Port = 2222, [string]$Key = (Join-Path $env:USERPROFILE '.ssh\id_ed25519_kindle'))
$wslKey = "/mnt/c/Users/<you>/.ssh/id_ed25519_kindle"
if ($Key -ne (Join-Path $env:USERPROFILE '.ssh\id_ed25519_kindle')) {
  $wslKey = $Key -replace '^C:', '/mnt/c' -replace '\\', '/'
}
wsl -d FedoraLinux-44 --exec bash /mnt/c/Users/<you>/Desktop/kindle-modding/kindle-backup.sh --host $KindleHost --port $Port --key $wslKey
