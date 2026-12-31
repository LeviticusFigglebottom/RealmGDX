#!/bin/bash
# rhythm.sh : small jobs stand first (0629) until two of them run, then behind the big ones (067): one big and two small run from then on
cd /home/user/w; for _ in $(seq 600); do n=$(grep -o 'worldgen-whole4-p4_gt3' running.json | wc -l); [ "$n" -ge 2 ] && { for f in q/0629_*; do mv $f q/067_${f#q/0629_}; done; echo "turned $(date -u +%T)"; exit; }; sleep .5; done
