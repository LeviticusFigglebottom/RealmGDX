#!/bin/bash
# direct.sh req tree label res://script args... : one job at once, beside the queue
cd /home/user/w; exec 7>/home/user/w/start.lock; [ -n "$SKIPHOLD" ] || flock 7; while [ -z "$SKIPHOLD" ] && { [ -e HOLD ] || [ -e PAUSE ]; }; do sleep .5; done; (sleep 3) 7>&7 & exec 7>&-; r=$1; t=$2; n=$3; s=$4; shift 4; mkdir -p res/$r; x=$(mktemp -d /home/user/w/xdg.XXXX); t0=$(date +%s); b=$(python3 -c "import json;print(len(json.load(open('/home/user/w/running.json'))))")
(cd $t; XDG_DATA_HOME=$x timeout -s KILL ${GUARD:-3600} /home/user/.cache/realmgdx-cloud/godot/godot --headless --path game --script $s ${1:+-- "$@"}) > res/$r/$n.log 2>&1; rc=$?
python3 - "$r" "$n" $rc $(( $(date +%s)-t0 )) $b <<'P'
import json,sys,time
r,n,rc,sec,b=sys.argv[1:]; t=open(f'/home/user/w/res/{r}/{n}.log',errors='replace').read(); rc=int(rc)
json.dump(dict(name=n,verdict='PASS' if rc==0 else 'guard' if rc==137 else 'red',rc=rc,sec=int(sec),peak='-',se=t.count('SCRIPT ERROR'),leak='leaked at exit' in t,beside=int(b),end=time.strftime('%H:%M',time.gmtime())),open(f'/home/user/w/res/{r}/{n}.json','w'))
P
rm -rf "$x"; echo "$n rc=$rc"
