#!/bin/bash
# Check emulator display + guest framework state. No guest writes.
set -u
cd "$HOME/eink-emulator"
echo "=== display state ==="
python3 scripts/eink-qmp.py --machine scribe1-5201 display 2>&1 | head -15
echo "=== guest processes ==="
timeout 30 ssh -n -o BatchMode=yes -o ConnectTimeout=5 \
  -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
  -i build/ssh/id_ed25519 -p 4022 root@127.0.0.1 \
  'cat /etc/prettyversion.txt; ps w | grep -i -m5 kpp | cut -c1-100; /sbin/initctl list 2>/dev/null | grep -i -m8 -e kpp -e framework -e lipc' 2>&1 | head -20
echo EMU-CHECK-DONE
