#!/bin/bash
# claim.sh REQ : 0 = the hub has no RES for it and ours is pushed; 1 = somebody has it. Run BEFORE add.py.
cd /home/user/hub; f=docs/cloud/gate/RES_$1.md
git fetch -q origin claude/cloud-hub; git cat-file -e origin/claude/cloud-hub:$f 2>/dev/null && { echo "TAKEN:"; git show origin/claude/cloud-hub:$f | head -3; exit 1; }
case "$1" in *_gt6) ;; *) o=$(git ls-tree --name-only origin/claude/cloud-hub docs/cloud/gate/ | grep "/RES_$1_gt"); [ -n "$o" ] && { echo "PARTS TAKEN: $o"; exit 1; };; esac
echo "taken by GT6, $(date -u '+%Y-%m-%d %H:%M') UTC" > $f; /home/user/gt6/push.sh "GT6 takes $1" $f
git show origin/claude/cloud-hub:$f | grep -q GT6 && { echo OURS; rm $f.x 2>/dev/null; exit 0; } || { echo LOST; exit 1; }
