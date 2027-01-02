#!/bin/bash
# redinfo.sh <suite> : what a red of the sweep says, its test's last commits, and its rows on other pages
cd /home/user/w; n=$1; f=$(ls -t res/0101_idle_sk-after-sweep_gt3/$n*.log | head -1)
grep -iE 'FAIL|SUMMARY|passed' $f | grep -v '^region' | cut -c1-700 | head -${2:-14}; grep 'SCRIPT ERROR' $f | sort | uniq -c | sort -rn | head -4 | cut -c1-240
T=$(cd nab; git ls-files | grep "/$n.gd$"); echo "$T"; git -C nab log --format='%h %ad %s' --date=short -3 -- $T | cut -c1-170
grep -rhE "^\| *$n[ ~|]" hub/docs/cloud/gate | sort -u | tail -5 | cut -c1-160; tail -2 runner.log | cut -c1-120; cat running.json | cut -c1-400
