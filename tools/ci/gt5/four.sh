#!/bin/bash
# four.sh A|B : the recipe of 1225_180254_perf-four, in the runner's worktree
D=/home/user/gt/fo$1; rm -rf /home/user/gt/fo$1; mkdir -p $D/s $D/p; L=$D/log.txt
if [ $1 = A ]; then REALM_REGION=1 timeout 1800 $G --headless --verbose --path game -- --flow-probe --flow-probe-settle=8 --saves-root=$D/s --prefs-dir=$D/p > $L 2>&1; r=$?
else timeout 600 $G --headless --verbose --path game --quit-after 120 -- --scene valley --saves-root=$D/s --prefs-dir=$D/p > $L 2>&1; r=$?; fi
echo "exit code $r"; [ $1 = A ] && grep -aE '^(AT TITLE|ORPHAN|AGAIN)' $L | cut -c1-600
echo "script errors in the log: $(grep -ac '^ *SCRIPT ERR'OR $L)"; grep -a -m3 -A1 '^ *SCRIPT ERROR' $L | cut -c1-400
grep -a 'ObjectDB instances' $L | head -3; echo "--- Leaked instance, sorted: $(grep -ac '^Leaked instance' $L) in all"
grep -a "^Leaked instance" $L | sed 's/:[0-9]\{4,\}//; s/<[^>]*>//g; s/[0-9]\{4,\}/N/g' | sort | uniq -c | sort -rn | head -60 | cut -c1-300
exit $r
