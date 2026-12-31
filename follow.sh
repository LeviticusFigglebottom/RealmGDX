#!/bin/bash
# follow.sh <tree> <branch> <req_gt3>... : the waiting jobs of a fast lane go to the newest commit of its branch; reqs.json follows (rows already pushed keep their note)
cd /home/user/w; t=$1; b=$2; shift 2; git -C /home/user/RealmGDX fetch -q origin $b; c=$(git -C /home/user/RealmGDX rev-parse FETCH_HEAD); [ "$(git -C $t rev-parse HEAD)" = "$c" ] && { echo "already ${c:0:9}"; exit; }
./hop.sh $t $c | cut -c1-200; [ "$(git -C $t rev-parse HEAD)" = "$c" ] || exit 1
python3 - ${c:0:9} "$@" <<'Q'
import json,sys
p='/home/user/w/reqs.json'; d=json.load(open(p))
for k in sys.argv[2:]: d[k]['commit']=sys.argv[1]
json.dump(d,open(p,'w'),indent=1)
Q
