# Run the Scribe 1 emulator with a graphical window (WSLg).
# The QEMU window opens on your Windows desktop; close it (or Ctrl-C here)
# to stop the emulator. SSH stays available for agents on port 4042.
# First boot takes several minutes (opkg install + framework start).
wsl -d FedoraLinux-44 --exec bash -lc 'export PATH="$HOME/bin:$PATH" && cd ~/eink-emulator && ./eink run scribe1-5203dl --ssh-port 4042 --wifi-ssh-port 4043'
