#!/bin/bash
# writes and pushes the RES of every mapped request whose state changed
cd /home/user/gt8; G=/home/user/w/hub/docs/cloud/gate
exec 7>pub.lock; flock 7
python3 whose.py
while read p r b; do
 k=$( (ls done | grep "^$p\."; ls jobs running | grep -c "[_]*$p\.") | md5sum); [ "$k" = "$(cat pubd.$p 2>/dev/null)" ] && continue
 [ -n "$(ls done | grep "^$p\.")" ] || continue
 python3 rep.py $p $r "$b" >/dev/null || { echo "REP FAIL $p"; continue; }
 { cat sec_$r.md; [ -s notes_$r.md ] && { echo; cat notes_$r.md; }; echo; cat keep/$r.md; } > $G/RES_$r.md
 f="docs/cloud/gate/RES_$r.md"; [ -f $G/RES_${r}_rows.md ] && f="$f docs/cloud/gate/RES_${r}_rows.md"
 ./push.sh "GT8: $r" $f >/dev/null && echo "$k" > pubd.$p || echo "PUSH FAIL $r"
done < map
