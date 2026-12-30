#!/bin/bash
# sums.sh : the worldgen comparison A against B, for each seed and number
cd /home/user/gt/logs; for A in 1230_032006_worldgen_gt5__sums_*_A.log; do B=${A%_A.log}_B.log; [ -f $B ] || continue; t=${A#*sums_}; for k in $(grep -oE '^SUM s[0-9]+ r[0-9]+' $A $B -h | sort -u | tr ' ' '_'); do p=$(echo $k | tr _ ' ')
 echo "${t%_A.log} $p: A $(grep -c "^$p " $A) B $(grep -c "^$p " $B) differing $(diff <(grep "^$p " $A) <(grep "^$p " $B) | grep -c '^<')"; done; grep -h '^ *LAID' $B | cut -c1-200; done
