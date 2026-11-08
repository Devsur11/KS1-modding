#!/bin/bash
# Verify kppmods activation on emulator and capture the screen.
set -u
cd "$HOME/eink-emulator"
export PATH="$HOME/bin:$PATH"
echo "=== pending jobs ==="
timeout 30 ssh -n -o BatchMode=yes -o ConnectTimeout=5 \
  -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
  -i build/ssh/id_ed25519 -p 4022 root@127.0.0.1 \
  '. /var/local/kindle-opkg/env 2>/dev/null; kppmod status' 2>/dev/null \
  | python3 -c "import sys,json; print('pending:', json.load(sys.stdin).get('pending_jobs'))"
python3 scripts/eink-qmp.py --machine scribe1-5201 screendump /tmp/emu-kppmods.ppm
python3 /mnt/c/Users/<you>/Desktop/kindle-modding/convert-shot.py /tmp/emu-kppmods.ppm /mnt/c/Users/<you>/Desktop/kindle-modding/emu-kppmods.png
echo VERIFY-DONE
