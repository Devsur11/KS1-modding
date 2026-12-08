# Run the Scribe 1 emulator with a graphical window (WSLg).
# The QEMU window opens on the Windows desktop; close it (or Ctrl-C here) to
# stop the emulator. SSH stays available on the configured emulator port.
# First boot takes several minutes (opkg install + framework start).
#
# Values come from .env (EMU_MACHINE, EMU_SSH_PORT, EMU_WIFI_SSH_PORT).
param(
    [string]$Machine = "",
    [int]$SshPort = 0,
    [int]$WifiSshPort = 0
)
. "$PSScriptRoot\_common.ps1"

if (-not $Machine) { $Machine = Get-EnvValue 'EMU_MACHINE' 'scribe1-5203dl' }
if ($SshPort -eq 0) { $SshPort = [int](Get-EnvValue 'EMU_SSH_PORT' '4042') }
if ($WifiSshPort -eq 0) { $WifiSshPort = [int](Get-EnvValue 'EMU_WIFI_SSH_PORT' '4043') }
$emuDir = (Get-EnvValue 'EMU_DIR' '~/eink-emulator') -replace '^~', '$HOME'

$command = "export PATH=`"`$HOME/bin:`$PATH`" && cd `"$emuDir`" && ./eink run $Machine --ssh-port $SshPort --wifi-ssh-port $WifiSshPort"
& wsl -d $script:WslDistro --exec bash -lc $command
exit $LASTEXITCODE
