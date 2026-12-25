#!/bin/bash
# named.sh REQ : who has written anything on it (look BEFORE entering a request by hand)
cd /home/user/hub; git fetch -q origin claude/cloud-hub; for f in $(git ls-tree --name-only origin/claude/cloud-hub docs/cloud/gate/ | grep "RES_$1"); do echo "$f: $(git show origin/claude/cloud-hub:$f | grep -iE 'aken|to come:' | head -2 | cut -c1-260 | tr '\n' ' ')"; done; echo "-- end"
