#!/bin/bash
# partreq.sh <req> <tree> <prio> suite... : take a part of somebody's request, in a RES file of its own (_gt3)
cd /home/user/w; r=$1; t=$2; p=$3; shift 3; H=origin/claude/cloud-hub; n=${r}_gt3
git -C hub fetch -q origin claude/cloud-hub
# what others have named on their "taken" lines is not taken again
[ -n "$FORCE" ] || o=$(for f in $(git -C hub ls-tree --name-only $H docs/cloud/gate/ | grep "RES_$r" | grep -v _gt3.md); do git -C hub show $H:$f | head -14 | grep -iE 'taken|still to come'; done | grep -oE '(test_[a-z0-9_]+|data_tools|caches)' | sort -u)
s=(); for x in "$@"; do grep -qx "$x" <<<"$o" && echo "ALREADY NAMED BY ANOTHER: $x" || s+=("$x"); done; set -- "${s[@]}"; [ $# -gt 0 ] || { echo "nothing left"; exit 1; }
q=$(git -C hub show $H:docs/cloud/gate/REQ_$r.md); b=$(sed -n 's/^- branch: *\([^ ]*\).*/\1/p' <<<"$q"); c=$(sed -n 's/^- commit: *\([0-9a-f]*\).*/\1/p' <<<"$q"); b=${BR:-$b}; c=${SHA:-$c}
mkdir -p stage/docs/cloud/gate; echo "# Result $n (taken by GT3, $(date -u +%H:%M) UTC: $*)" > stage/docs/cloud/gate/RES_$n.md
o=$(./say.sh "GT3: takes a part of $r" "GT3 takes of $r (${c:0:8}): $*. Results in RES_$n.md." docs/cloud/gate/RES_$n.md); echo "$o"; [ "$o" = pushed ] || exit 1
git -C /home/user/RealmGDX fetch -q origin $b; ls hub/docs/cloud/gate/seen.py >/dev/null 2>&1 && timeout 60 python3 hub/docs/cloud/gate/seen.py --repo /home/user/RealmGDX --sha $c "$@" | cut -c1-200   # the owner's word, 17:40 ET: read this before the runs start
 [ -d $t ] || git -C /home/user/RealmGDX worktree add --detach -q /home/user/w/$t $c; [ "$(git -C $t rev-parse HEAD)" = "$c" ] || { echo "TREE NOT AT $c"; exit 1; }
python3 - "$n" "$b" "$c" <<'P'
import json,sys
p='/home/user/w/reqs.json'; d=json.load(open(p)); d[sys.argv[1]]=dict(branch=sys.argv[2],commit=sys.argv[3][:9]); json.dump(d,open(p,'w'),indent=1)
P
[ -n "$NOADD" ] || python3 add.py $p $n /home/user/w/$t "$@"; python3 peaks.py; [ -f tc_$t.log ] || pgrep -f "prep.sh $t" >/dev/null || (nohup setsid ./prep.sh $t >/dev/null 2>&1 &)
