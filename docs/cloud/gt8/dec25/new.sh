#!/bin/bash
# new.sh <from hhmmss>: requests since then with who has them; prints the unclaimed ones
cd /home/user/w/hub/docs/cloud/gate; git pull -q --rebase origin claude/cloud-hub
for r in REQ_1225_*.md REQ_1226_*.md; do [ -e $r ] || continue; b=${r#REQ_}; b=${b%.md}; [[ $b < 1225_$1 ]] && continue
 o=$(ls RES_$b* 2>/dev/null|sed 's/.*_//;s/.md//'|tr '\n' ' '); echo "=== $b | $o"; [ -z "$o" ] && tail -n +2 $r | head -c 1300; done
