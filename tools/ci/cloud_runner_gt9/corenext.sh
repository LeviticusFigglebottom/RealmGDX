#!/bin/bash
# corenext.sh <n>: the next n suites of my part of the core list
cd /home/user/gt9; . ./env.sh; C=$(git -C ../RealmGDX rev-parse 26718368); Q=1225_192412_z-b10-last-core_gt9
S=$(head -$1 corelist.txt); sed -i "1,$1d" corelist.txt; [ -z "$S" ] && { echo none left; exit; }
[ -f notes/$Q.md ] || echo "The core list on batch 10's last head, the part that was GT9's in 1225_111441_z-b9-core and that nobody had answered: test_ws9_prop_baker to the suite before test_db_secret_search, 96 suites. I name them a handful at a time, as I begin them; asked requests go before them." > notes/$Q.md
printf '\n**Taken by GT9, %s UTC: %s.** What is not named here is free.\n' $(date -u +%H:%M) "$(echo $S | sed 's/ /, /g')" >> notes/$Q.md
for s in $S; do python3 add.py $Q claude/cloud-z-batch10 $C 5 "$s ;; timeout=3000" > /dev/null; done; python3 runner.py $Q; wc -l < corelist.txt
