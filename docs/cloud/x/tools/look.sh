#!/bin/bash
# look.sh N : the last N results, the red rows of the failed ones, what runs, the inbox
S=$(dirname $(dirname $(readlink -f $0))); cd $S/q; date -u +%H:%M; tail -$1 results.txt; cat running.txt
for f in $(tail -$1 results.txt | awk '$2=="FAIL"{print $3}'); do echo "== $f"; grep -h "^FAIL\|^CHECK FAIL\|SCRIPT ERROR\|WHY" logs/$f.log | cut -c1-600 | head -8; done
cd $S/hub; git pull -q --rebase origin claude/cloud-hub; git log -1 --format='inbox %h %cd %s' -- docs/cloud/INBOX_X.md
