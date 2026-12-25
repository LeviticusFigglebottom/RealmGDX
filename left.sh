#!/bin/bash
# left.sh <req> : the suites of a request nobody's RES file names
cd /home/user/w; H=origin/claude/cloud-hub; git -C hub fetch -q origin claude/cloud-hub
t=$(for g in $(git -C hub ls-tree --name-only $H docs/cloud/gate/ | grep "RES_$1"); do git -C hub show $H:$g; done | grep -oE 'test_[a-z0-9_]+' | sort -u)
for s in $(git -C hub show $H:docs/cloud/gate/REQ_$1.md | grep -- '- suites:' | grep -oE 'test_[a-z0-9_]+'); do grep -qx "$s" <<<"$t" || echo -n "$s "; done; echo
