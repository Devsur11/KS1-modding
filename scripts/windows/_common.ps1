# Shared helpers for the Windows entry points. Dot-source from each wrapper:
#   . "$PSScriptRoot\_common.ps1"
$script:RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path

function Read-DotEnv {
    param([Parameter(Mandatory)][string]$Path)
    $map = @{}
    if (-not (Test-Path -LiteralPath $Path)) { return $map }
    foreach ($raw in Get-Content -LiteralPath $Path) {
        $line = $raw.Trim()
        if (-not $line -or $line.StartsWith('#')) { continue }
        if ($line -match '^export\s+(.+)$') { $line = $Matches[1] }
        $eq = $line.IndexOf('=')
        if ($eq -lt 1) { continue }
        $key = $line.Substring(0, $eq).Trim()
        $value = $line.Substring($eq + 1).Trim()
        if ($value.Length -ge 2) {
            $first = $value[0]
            $last = $value[$value.Length - 1]
            if (($first -eq '"' -and $last -eq '"') -or ($first -eq "'" -and $last -eq "'")) {
                $value = $value.Substring(1, $value.Length - 2)
            }
        }
        $map[$key] = $value
    }
    return $map
}

$script:EnvFile = [Environment]::GetEnvironmentVariable('KINDLE_ENV_FILE')
if (-not $script:EnvFile) { $script:EnvFile = Join-Path $script:RepoRoot '.env' }
$script:Env = Read-DotEnv $script:EnvFile

function Get-EnvValue {
    param(
        [Parameter(Mandatory)][string]$Name,
        [string]$Default = ''
    )
    $fromProcess = [Environment]::GetEnvironmentVariable($Name)
    if (-not [string]::IsNullOrWhiteSpace($fromProcess)) { return $fromProcess }
    if ($script:Env.ContainsKey($Name) -and -not [string]::IsNullOrWhiteSpace($script:Env[$Name])) {
        return $script:Env[$Name]
    }
    return $Default
}

$script:WslDistro = Get-EnvValue 'WSL_DISTRO' ''
if (-not $script:WslDistro) {
    throw "WSL_DISTRO is not set. Copy .env.example to .env and edit it."
}

function Convert-WindowsPathToWsl {
    param([Parameter(Mandatory)][string]$Path)
    $full = (Resolve-Path -LiteralPath $Path).Path
    $drive = $full.Substring(0, 1).ToLower()
    return '/mnt/' + $drive + (($full.Substring(2)) -replace '\\', '/')
}

function Resolve-KeyPath {
    param([Parameter(Mandatory)][string]$Path)
    if ($Path -match '^/') { return $Path }
    if ($Path -match '^[A-Za-z]:') { return Convert-WindowsPathToWsl $Path }
    return Convert-WindowsPathToWsl (Join-Path $script:RepoRoot $Path)
}

function Invoke-RepoBash {
    param(
        [Parameter(Mandatory)][string]$Script,
        [string[]]$Arguments = @()
    )
    $wslScript = Convert-WindowsPathToWsl (Join-Path $script:RepoRoot $Script)
    & wsl -d $script:WslDistro --exec bash $wslScript @Arguments
    exit $LASTEXITCODE
}
