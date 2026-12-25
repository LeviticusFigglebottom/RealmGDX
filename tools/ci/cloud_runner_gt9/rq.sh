#!/bin/bash
# rq.sh <req>: read-only: the request and who has what
cd /home/user/RealmGDX; git fetch -q origin claude/cloud-hub; X=origin/claude/cloud-hub
for r in "$@"; do git ls-tree --name-only $X docs/cloud/gate/ | grep -E "/(REQ|RES)_$r" | while read f; do echo "== ${f##*/}"; case $f in *REQ*) git show $X:$f;; *) git show $X:$f | grep -iE 'taken|free|to come|supersed' | cut -c1-700;; esac; done; done; date -u
