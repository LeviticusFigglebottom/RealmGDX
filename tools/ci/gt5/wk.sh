#!/bin/bash
# wk.sh TASKOUT : woke.sh without the old open requests, then position, inbox, free of today
cd /home/user/gt; ./woke.sh "$1" | grep -v '^- ' | sed -E 's/^OPEN .*\): /OPEN /' | grep -vE '^OPEN . (0101_0|1231|0101_1[0-4])' | cut -c1-${2:-800} | head -60; date -u
wc -l <events.log>evpos; git -C /home/user/hub log --oneline 0c526758c427..origin/claude/cloud-hub -- docs/cloud/INBOX_GT5.md
timeout 60 python3 free.py 5 | grep -E '0101_1[5-9]|0101_2|0102' | grep -v motion | cut -c1-250
