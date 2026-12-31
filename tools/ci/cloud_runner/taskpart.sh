#!/bin/bash
# taskpart.sh REQ TREE PRIO suites... : take a part; branch and commit read from the request itself
cd /home/user/gt7; q=$1 t=$2 p=$3; shift 3; R=../hub/docs/cloud/gate/REQ_$q.md
b=$(grep -oP '(?<=branch: )\S+' $R | head -1); c=$(grep -oP '(?<=commit: )\w+' $R | head -1); c=${C:-$c}; s="$*"
git -C /home/user/RealmGDX cat-file -e $c 2>/dev/null || git -C /home/user/RealmGDX fetch -q origin ${b}
./take.sh ${q}_gt7 $t ${c:0:9} $p ${BASE:--} "$b ${c:0:9}. **Taken by GT7, $(date -u +%H:%M) UTC: ${s// /, }.** What is not named here is not mine." "" "$@"
python3 render.py; flock hub.lock ./push.sh "GT7: takes a part of $q"; head -2 out/docs/cloud/gate/RES_${q}_gt7.md
