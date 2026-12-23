#!/bin/bash
cd /home/user/gt7; date -u +%H:%M; ls jobs/*.run | sed 's#.*/##'; echo "kills $(dmesg | grep -c 'Killed process')"; cat status.txt; echo
python3 - "${1:-25}" <<'P'
import json,sys
L=[json.loads(l) for l in open('results.jsonl')]
for o in L[-int(sys.argv[1]):]: print(o['end'],o['tree'],o['suite'],o['rc'],o['secs'],o['se'],o['peak'],'BASE' if o['id'].endswith('_base') else '')
P
git -C /home/user/hub log origin/claude/cloud-hub --grep=GT7 -1 --format='pushed %ad'; git -C /home/user/hub log -1 --format='inbox %ad' -- docs/cloud/INBOX_GT7.md
