#!/bin/bash
# part.sh REQ PRIO suite... : take only these suites of a request, into RES_<REQ>_gt6.md
cd /home/user/gt6; Q0=$1; P=$2; shift 2; R=${Q0}_gt6; Q=/home/user/hub/docs/cloud/gate/REQ_$Q0.md
C=$(sed -n 's/^- commit: //p' $Q | grep -oE '[0-9a-f]{9,40}' | head -1); B=$(sed -n 's/^- branch: \([^ ]*\).*/\1/p' $Q)
[ -n "$SHA" ] && C=$SHA  # another commit than the one asked
./claim.sh $R || exit 1
printf 'taken by GT6: suites %s, %s UTC. **What is not named here is free.**\n' "$(echo $* | sed 's/ /, /g')" "$(date -u +%H:%M)" > notes/$R.md
git -C /home/user/RealmGDX fetch -q origin $B; [ -d /home/user/w/${C:0:8} ] || git -C /home/user/RealmGDX worktree add --detach /home/user/w/${C:0:8} $C 2>&1 | tail -1
python3 add.py $R $B $C $P $* | wc -l
for s in $*; do find /home/user/w/${C:0:8}/game -name $s.gd | grep -q . || echo "NOT ON COMMIT: $s"; done
python3 runner.py $R; echo "tip $(git -C /home/user/RealmGDX rev-parse --short=8 FETCH_HEAD) asked ${C:0:8}"
