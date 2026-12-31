#!/bin/bash
# clean.sh: remove my own checkouts that no waiting or running job needs and that hold no change to a tracked file; keeps the bases to borrow from
cd /home/user/w; need=$(python3 - <<'P'
import json
D={(r['req'],r['label']) for f in('results.jsonl','drop.jsonl') for r in map(json.loads,open('/home/user/w/'+f))}
print(' '.join({j['tree'] for j in map(json.loads,open('/home/user/w/jobs.jsonl')) if (j['req'],j['label']) not in D}))
P
); keep="$need fab4e31a 7a5b8101 bc8473f1 67c50e61 f80293d9 acf206cf"
for d in */.go; do t=${d%/.go}; case " $keep " in *" $t "*) continue;; esac
 pgrep -f "w/$t/game" >/dev/null && continue; [ "$(git -C $t status --porcelain -uno | wc -l)" = 0 ] || { echo "changed: $t"; continue; }
 sed -i "s/\b$t\b//" tc_queue; git -C /home/user/RealmGDX worktree remove --force $PWD/$t && echo "gone $t"; done; df -h . | tail -1
