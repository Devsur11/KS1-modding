# Shared helpers for the Windows entry points. Dot-source from each wrapper:
#   . "$PSScriptRoot\_common.ps1"
$script:RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$script:WslDistro = if ($env:WSL_DISTRO) { $env:WSL_DISTRO } else { 'FedoraLinux-44' }

function Convert-WindowsPathToWsl {
    param([Parameter(Mandatory)][string]$Path)
    $full = (Resolve-Path -LiteralPath $Path).Path
    $drive = $full.Substring(0, 1).ToLower()
    return '/mnt/' + $drive + (($full.Substring(2)) -replace '\\', '/')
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
