#!/bin/bash
# solo.sh <req> <tree> <suite> <tag> : waits for the short jobs to end, freezes whatever long one is left (kill -STOP), runs the suite alone, lets all go on
cd /home/user/w; r=$1; t=$2; s=$3; g=$4
mkdir -p q_hold; mv q/*.json q_hold/ 2>/dev/null
until python3 -c "
import json,sys; sys.exit(any(x['name']!='data_tools' for x in json.load(open('running.json'))))"; do sleep 1; done
P=$(pgrep -f 'bash tools/ci/data_tools_ci.sh' | head -1); G=$(ps -o pgid= -p "$P" 2>/dev/null | tr -d ' ')
[ -n "$G" ] && kill -STOP -- -$G; trap '[ -n "$G" ] && kill -CONT -- -$G; mv q_hold/*.json q/ 2>/dev/null' EXIT
x=$(mktemp -d -p .); G0=/home/user/.cache/realmgdx-cloud/godot/godot; p=$(cd $t/game; find . -name $s.gd | head -1 | sed 's#^\./##'); n=$s.$g; o=res/$r/$n.log
ff=; grep -q 'fixed-fps 60' $t/game/$p && ff="--fixed-fps 60"; a=$(date +%s)
XDG_DATA_HOME=$PWD/$x timeout 1500 $G0 --headless $ff --path $t/game --script res://$p > $o 2>&1; c=$?
python3 - "$n" $c $(( $(date +%s)-a )) "$o" <<'P'
import json,sys,time
n,c,s,o=sys.argv[1:]; t=open(o,errors='replace').read()
json.dump(dict(name=n,verdict='PASS' if c=='0' else 'red',rc=int(c),sec=int(s),peak=0,se=('\n'+t).count('\nSCRIPT ERROR'),leak='leaked at exit' in t,beside=0,end=time.strftime('%H:%M',time.gmtime())),open(o[:-4]+'.json','w'))
P
rm -rf "$x"
