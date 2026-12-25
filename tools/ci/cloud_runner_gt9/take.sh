#!/bin/bash
# take.sh <req> <prio> [suite...]: claims the named suites (all when none), adds them on the request's own commit, fetches the tree
cd /home/user/gt9; . ./env.sh; R=$1; P=$2; shift 2; X=origin/claude/cloud-hub; git -C ../RealmGDX fetch -q origin claude/cloud-hub
T=$(git -C ../RealmGDX show $X:docs/cloud/gate/REQ_$R.md); B=$(echo "$T" | grep -m1 'branch:' | grep -oE 'claude/[A-Za-z0-9_./-]+' | head -1); git -C ../RealmGDX fetch -q origin $B
C=$(git -C ../RealmGDX rev-parse $(echo "$T" | grep -m1 'commit:' | grep -oE '\b[0-9a-f]{7,40}\b' | head -1)); S="$*"; A=0; [ -z "$S" ] && { A=1; S=$(echo "$T" | grep '^- suites' | grep -oE '\btest_\w+' | sort -u | tr '\n' ' '); }
for f in $(git -C ../RealmGDX ls-tree --name-only $X docs/cloud/gate/ | grep "RES_$R" | grep -v _gt9); do W=$(git -C ../RealmGDX show $X:$f | grep -iE 'taken'); echo "$f: $W" | cut -c1-400; [ -n "$W" ] && [ -z "$FORCE" ] && { echo 'OTHERS HAVE A PART: look, then FORCE=1'; exit 3; }; done; Q=${R}_gt9; echo "**Taken by GT9, $(date -u +%H:%M) UTC: $(echo $S | sed 's/ /, /g').** What is not named here is free." > notes/$Q.md
for s in $S; do python3 add.py $Q $B $C $P "$s ;; timeout=3000" >/dev/null; done; rm -f state/base_$Q.md; python3 runner.py $Q
(setsid nohup python3 prefetch.py $C >> logs/prefetch.log 2>&1 &); echo "$B $C"; echo "$T" | cut -c1-500
git -C ../RealmGDX fetch -q origin claude/cloud-hub; for f in $(git -C ../RealmGDX ls-tree --name-only $X docs/cloud/gate/ | grep "RES_$R" | grep -v _gt9); do echo "$f: $(git -C ../RealmGDX show $X:$f | grep -iE 'taken' | head -2 | cut -c1-300)"; done
