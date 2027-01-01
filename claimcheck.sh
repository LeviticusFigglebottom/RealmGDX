#!/bin/bash
# claimcheck.sh <req>: who has a page for it, freshly fetched. Run BEFORE partreq.sh
cd /home/user/w/hub; git fetch -q origin claude/cloud-hub; for f in $(git ls-tree --name-only origin/claude/cloud-hub docs/cloud/gate/ | grep "RES_$1" | grep -v _gt3); do echo "$f: $(git show origin/claude/cloud-hub:$f | grep -iE 'taken|has:' | head -2 | cut -c1-300)"; done
