#!/bin/bash
# look2.sh OUTFILE : what woke me, the rows, the newest inbox section, red lines of the last runs, the order of T's and others' open suites
cut -c1-700 "$1"; date -u; cd /home/user/gt10; ./st.sh | tail -${2:-26}; tail -2 logs/prefetch.log
git -C /home/user/RealmGDX show origin/claude/cloud-hub:docs/cloud/INBOX_GT10.md | awk '/^### /{b=""} {b=b"\n"$0} END{print b}' | cut -c1-900
for f in $(ls -t logs/*.log | grep _gt10_ | head -12); do x=$(grep -hE '^ *(CHECK )?FAIL |\[FAIL\]|SCRIPT ERROR:' $f | head -5 | cut -c1-260); [ -n "$x" ] && echo "== ${f#logs/}" && echo "$x"; done
git -C /home/user/RealmGDX fetch -q origin; python3 round2.py 0 all 2>/dev/null | head -14 | cut -c1-330
echo "-- new requests and who has them"; G="git -C /home/user/RealmGDX"; for r in $($G ls-tree --name-only origin/claude/cloud-hub docs/cloud/gate/ | grep -oE 'REQ_010[1-9]_.*' | sed 's/REQ_//;s/.md$//' | sort | tail -14); do echo "$r $($G show origin/claude/cloud-hub:docs/cloud/gate/REQ_$r.md | sed -n 's/^- commit: //p' | cut -c1-10) $($G ls-tree --name-only origin/claude/cloud-hub docs/cloud/gate/ | grep "RES_$r" | grep -oE 'gt[0-9]+\.md' | tr '\n' ' ')"; done
