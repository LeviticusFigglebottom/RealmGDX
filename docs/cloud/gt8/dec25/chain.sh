#!/bin/bash
# chain.sh <prefix> <wt> <guard> <suite> <argname> <v1> <v2> ...: one part after the other in one slot, a verdict file for each
p=$1 w=$2 g=$3 s=$4 a=$5; shift 5; cd /home/user/gt8
for v in "$@"; do n=$p.${s}_${a}_$v; [ -e done/$n ] && continue; t=$(date +%s); XDG_DATA_HOME=$(mktemp -d /home/user/gt8/xdg.XXXX) ./g.sh $w $g $s -- $a=$v > logs/$n.log 2>&1; rc=$?
echo "rc=$rc secs=$(( $(date +%s)-t )) se=$(grep -c '^SCRIPT ERROR:' logs/$n.log) leak=$(grep -ciE 'orphan|leaked' logs/$n.log)" > done/$n; done
