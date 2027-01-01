#!/bin/bash
# go.sh DIR REQ PRIO suites... : moves the tree DIR to REQ's commit (or lets the runner make one) and claims; probes print whole
cd /home/user/gt10; D=$1; R=$2; P=$3; shift 3; G="git -C /home/user/RealmGDX"; X=$($G show origin/claude/cloud-hub:docs/cloud/gate/REQ_$R.md)
B=$(echo "$X" | sed -n 's/^- branch: *//p' | head -1); C=$(echo "$X" | sed -n 's/^- commit: *\([0-9a-f]*\).*/\1/p' | head -1); $G fetch -q origin "$B"; C=$($G rev-parse $C)
if [ ! -e /home/user/w/${C:0:8} ]; then O=$(git -C /home/user/w/$D rev-parse HEAD); setsid nohup ./switch.sh $D ${O:0:8} $C >> logs/prefetch.log 2>&1 & 
for i in $(seq 20); do [ -e /home/user/w/${C:0:8} ] && break; sleep 1; done; fi
S=(); M=(); for s in "$@"; do case $s in probe_*|table_*) M+=("$s ;; show=.");; *) S+=("$s");; esac; done
[ ${#M[@]} -gt 0 ] && { echo "probe_ and table_ rows are measurements: their lines are the answer, rc is no verdict." >> notes/${R}_gt10.md; CH= ./claim.sh $R $B $C $P "${M[@]}" | grep -c added; }
[ ${#S[@]} -gt 0 ] && CH="${CH-again}" ./claim.sh $R $B $C $P "${S[@]}" | grep -c added; [ -e /home/user/w/${C:0:8} ] && echo "tree ${C:0:8} in $D" || echo "tree waits: $D has open jobs"
