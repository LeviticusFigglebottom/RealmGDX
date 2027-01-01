#!/bin/bash
# red.sh : every ended suite with rc != 0 that I have not ticked off; red.sh ok <name>... ticks off
cd /home/user/gt8; touch acked; [ "$1" = ok ] && { shift; printf '%s\n' "$@" >> acked; exit; }
for f in done/*; do n=${f#done/}; grep -qoE 'rc=0\b|^0\b' $f || grep -qx -- "$n" acked || echo "UNREAD RED $n: $(head -c 80 $f | tr '\n' ' ')"; done
