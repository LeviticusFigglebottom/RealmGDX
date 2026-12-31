#!/bin/bash
# look.sh <req> <tool, e.g. zz_dbg9> : one short look of worldgen on wg17, claimed, whole output into the answer
cd /home/user/w; R=$1; s=$2; K=${R}_gt3; q=$(git -C hub show origin/claude/cloud-hub:docs/cloud/gate/REQ_$R.md); C=$(sed -n 's/^- commit: *//p' <<<"$q"); B=$(sed -n 's/^- branch: *//p' <<<"$q")
git -C /home/user/RealmGDX fetch -q origin $B; ./hop.sh wg17 $C | cut -c1-200; [ "$(git -C wg17 rev-parse HEAD)" = "$C" ] || exit 1
NOADD=1 ./partreq.sh $R wg17 010 $s | sed -n 1p; mkdir -p res/$K; printf '.*' > res/$K/LINES
python3 - $K $s <<'P'
import json,sys
K,s=sys.argv[1:]; W='/home/user/w/'
json.dump(dict(req=K,name=s,wt=W+'wg17',cmd='exec $G --headless --path game --script res://world/settlement/tools/'+s+'.gd',guard=1500,mem=3.6),open(W+f'q/010_{K}__{s}.json','w'))
P
