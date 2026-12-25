#!/bin/bash
# claim.sh <req> : takes a request only if no RES exists on the fresh hub
R=docs/cloud/gate/RES_$1.md; cd /home/user/w/hub; /home/user/gt8/push.sh x >/dev/null || exit 1
[ -e $R ] && [ "$(wc -c < $R)" -gt 5 ] && { echo "HAS RES:"; head -4 $R; exit 1; }
echo "# Result $1 (taken by GT8, $(date -u +%H:%M) UTC)" > $R
/home/user/gt8/push.sh "GT8 takes $1" $R >/tmp/claimout 2>&1 && grep -q "taken by GT8" $R && { q=$(echo $1 | sed "s,_gt8.*,,"); o=$(ls docs/cloud/gate/RES_${q}* 2>/dev/null | grep -v gt8); [ -n "$o" ] && echo "OTHERS: $o"; if [ -n "$o" ] && grep -qiE "taken by GT[0-9]+, [0-9:]+ UTC, whole" $o; then printf "# Result $1 (nothing here)\n\nAnother runner took all of it first: see $(for q in $o; do basename $q .md; done | xargs). GT8 runs none of it.\n" > $R; /home/user/gt8/push.sh "GT8 leaves $1 to the runner before it" $R; echo "TAKEN WHOLE BY OTHERS"; exit 1; fi; echo CLAIMED; exit 0; }; echo "NOT CLAIMED:"; head -3 $R; exit 1
