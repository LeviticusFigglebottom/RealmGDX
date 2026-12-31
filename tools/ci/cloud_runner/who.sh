#!/bin/bash
# who.sh: every request of 31 December and later, with suites nobody's RES names
flock /home/user/gt7/hub.lock bash -c "cd /home/user/hub && git fetch -q origin claude/cloud-hub && git reset -q --hard origin/claude/cloud-hub"
cd /home/user/hub/docs/cloud/gate; for r in REQ_1231_* REQ_0*; do [ -e $r ] || continue; n=${r%.md}; n=${n#REQ_}
 u=""; for s in $(grep 'suites:' $r | grep -oE 'test_\w+|data_tools|tool:|core' | sort -u); do [ "$s" = tool: ] && { ls RES_$n* >/dev/null 2>&1 || u="$u TOOL"; continue; }; cat RES_$n*.md 2>/dev/null | grep -qw $s || u="$u $s"; done
 [ -n "$u" ] && echo "FREE $n $(grep -oP '(?<=branch: )\S+' $r) $(grep -oP '(?<=commit: )\w{9}' $r):$u | $(ls RES_$n* 2>/dev/null | grep -oE '_gt[0-9]+b?' | tr '\n' ' ')"; done
