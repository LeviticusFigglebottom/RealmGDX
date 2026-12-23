#!/bin/bash
# claim.sh REQ "what" : fails if someone else has it
cd /home/user/gt7; R=RES_$1.md
flock hub.lock bash -c "cd /home/user/hub && git fetch -q origin claude/cloud-hub && git cat-file -e origin/claude/cloud-hub:docs/cloud/gate/$R 2>/dev/null" && { echo TAKEN; exit 1; }
printf '# RES %s\n- taken by GT7, %s\n' "$1" "$(date -u '+%F %H:%M UTC')" > out/docs/cloud/gate/$R
flock hub.lock ./push.sh "GT7: takes $1" && git -C /home/user/hub show origin/claude/cloud-hub:docs/cloud/gate/$R | head -2
