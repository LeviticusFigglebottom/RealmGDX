#!/bin/bash
# grab.sh REQ suites... : names them and enters them at once, before the core list
cd /home/user/gt10; R=$1; shift; Q=${R}_gt10
X=$(git -C /home/user/RealmGDX show origin/claude/cloud-hub:docs/cloud/gate/REQ_$R.md)
B=$(echo "$X" | sed -n 's/^- branch: *//p' | head -1); C=$(echo "$X" | sed -n 's/^- commit: *//p' | head -1)
L="$*"; echo "**Taken by GT10, $(date -u +%H:%M) UTC: ${L// /, }.** What is not named here is free. " >> notes/$Q.md
CHAIN="${CH:-again 86ae59887d17f9c17901e4ab49d78837c8509591}" python3 add.py $Q $B $C ${PRIO:-2} "$@" | grep added; python3 runner.py $Q
