#!/bin/bash
# bist.sh <tree> <suite[:args]> <sha>... : one suite on one commit after the other (generic bis.sh); results in res/zz_probe
cd /home/user/w; t=$1; u=$2; shift 2; mkdir -p res/zz_probe
for s in "$@"; do full=$(git -C $t rev-parse $s); while ! ./hop.sh $t $full >/dev/null; do sleep 2; done; until [ -f tc_$t.log ]; do sleep 1; done
 n=${u%%:*}; python3 add.py 003 zz_probe /home/user/w/$t "$u@3.4#$s" >/dev/null; until ls res/zz_probe/${n}*.$s.json >/dev/null 2>&1; do sleep 1; done; l=$(ls res/zz_probe/${n}*.$s.log | head -1); echo "$s: $(grep -hE 'FAILED|checks|SUMMARY|passed' $l | cut -c1-200 | tr '\n' ' ')"; done
