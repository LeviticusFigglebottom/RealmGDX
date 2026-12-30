#!/bin/bash
# s.sh OUTPUTFILE: digest of a wake, probes, and what is free
(flock /home/user/gt7/hub.lock bash -c "cd /home/user/hub && git fetch -q origin claude/cloud-hub && git reset -q --hard origin/claude/cloud-hub")
python3 /home/user/gt7/trim.py
cut -c1-420 "$1" | grep -v '^gem riv'; date -u +%H:%M; cd /home/user/hub/docs/cloud/gate
for r in REQ_1229_* REQ_123*; do [ -e $r ] || continue; n=${r%.md}; n=${n#REQ_}; cat RES_$n*.md 2>/dev/null | grep -qiE 'supersed|replaced by|taken whole|the whole list' && continue; u=""; for s in $(grep 'suites:' $r | grep -oE 'test_\w+|data_tools' | sort -u); do cat RES_$n*.md 2>/dev/null | grep -qw $s || u="$u $s"; done; [ -n "$u" ] && echo "FREE $n $(grep -oP '(?<=commit: )\w{9}' $r):$u"; done
