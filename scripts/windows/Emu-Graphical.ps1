# Run the Scribe 1 emulator with a graphical window (WSLg).
# The QEMU window opens on the Windows desktop; close it (or Ctrl-C here) to
# stop the emulator. SSH stays available on port 4042.
# First boot takes several minutes (opkg install + framework start).
#
# Requires the WSL runner at ~/eink-emulator (see docs/08-emulator.md).
param(
    [string]$Machine = $(if ($env:EMU_MACHINE) { $env:EMU_MACHINE } else { "scribe1-5203dl" }),
    [int]$SshPort = $(if ($env:EMU_SSH_PORT) { [int]$env:EMU_SSH_PORT } else { 4042 }),
    [int]$WifiSshPort = $(if ($env:EMU_WIFI_SSH_PORT) { [int]$env:EMU_WIFI_SSH_PORT } else { 4043 })
)
$script:WslDistro = if ($env:WSL_DISTRO) { $env:WSL_DISTRO } else { 'FedoraLinux-44' }
$command = "export PATH=`"`$HOME/bin:`$PATH`" && cd ~/eink-emulator && ./eink run $Machine --ssh-port $SshPort --wifi-ssh-port $WifiSshPort"
& wsl -d $script:WslDistro --exec bash -lc $command
exit $LASTEXITCODE
