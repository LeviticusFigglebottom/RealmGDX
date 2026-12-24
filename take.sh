#!/bin/bash
# take.sh <req> <tree> <prio> : claim REQ (first come), make the tree, queue its suites
cd /home/user/w; r=$1; t=$2; p=$3; H=origin/claude/cloud-hub
git -C hub fetch -q origin claude/cloud-hub
git -C hub cat-file -e $H:docs/cloud/gate/RES_$r.md 2>/dev/null && { echo "ALREADY TAKEN: $(git -C hub show $H:docs/cloud/gate/RES_$r.md | head -1)"; exit 1; }
q=$(git -C hub show $H:docs/cloud/gate/REQ_$r.md); b=$(sed -n 's/^- branch: *//p' <<<"$q"); c=$(sed -n 's/^- commit: *//p' <<<"$q"); s=$(sed -n 's/^- suites: *//p' <<<"$q")
mkdir -p stage/docs/cloud/gate; echo "# Result $r (taken by GT3, $(date -u +%H:%M) UTC)" > stage/docs/cloud/gate/RES_$r.md
./say.sh "GT3: takes $r" "GT3 takes $r (${c:0:8})." docs/cloud/gate/RES_$r.md | tail -1
git -C /home/user/RealmGDX fetch -q origin $b; [ -z "$KEEP" ] && [ -d $t ] && [ "$(git -C $t rev-parse HEAD)" != "$c" ] && { git -C $t checkout -q -f $c; rm -f tc_$t.log; }; [ -d $t ] || git -C /home/user/RealmGDX worktree add --detach /home/user/w/$t $c 2>&1 | tail -1
[ -n "$KEEP" ] || [ "$(git -C $t rev-parse HEAD)" = "$c" ] || { echo "TREE $t IS NOT AT $c"; exit 1; }
python3 - "$r" "$b" "$c" <<'P'
import json,sys
p='/home/user/w/reqs.json'; d=json.load(open(p)); d[sys.argv[1]]=dict(branch=sys.argv[2],commit=sys.argv[3][:9]); json.dump(d,open(p,'w'),indent=1)
P
[ $# -gt 3 ] || python3 add.py $p $r /home/user/w/$t $(tr ' ' '\n' <<<"$s" | grep -E '^(test_|data_tools)'); python3 peaks.py
[ "$4" = byhand ] || grep -q 'native smoke OK' tc_$t.log 2>/dev/null || (nohup setsid ./prep.sh $t > /dev/null 2>&1 8>&- 9>&- &)
