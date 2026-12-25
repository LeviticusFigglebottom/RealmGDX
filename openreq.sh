#!/bin/bash
# openreq.sh [pattern] : requests without any RES file
cd /home/user/w/hub; git fetch -q origin claude/cloud-hub; H=origin/claude/cloud-hub; L=$(git ls-tree --name-only $H docs/cloud/gate/ | sed 's#.*/##')
for r in $(grep -oE "^REQ_${1:-122[56789]_}[^ ]*" <<<"$L" | sed 's/REQ_//;s/.md//'); do grep -q "^RES_$r" <<<"$L" || echo "$r | $(git show $H:docs/cloud/gate/REQ_$r.md | grep -E '^- (branch|commit|suites)' | cut -c1-420 | tr '\n' ' ')"; done
