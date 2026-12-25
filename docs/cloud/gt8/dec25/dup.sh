#!/bin/bash
# dup.sh: waiting jobs whose suite already has a verdict from another runner in the same request
cd /home/user/gt8; G=/home/user/w/hub/docs/cloud/gate
for j in $(ls jobs | grep -vE 'toolchain|BASE_|again|byhand'); do n=${j#*_}; p=${n%%.*}; s=${n#*.}; r=$(awk -v p=$p '$1==p{print $2}' map); [ -n "$r" ] || continue; q=${r%_gt8}; o=$(ls $G/RES_${q}*.md | grep -v "RES_${r}.md"); [ -n "$o" ] && grep -lE "^\| *$s[ |(].*(pass|PASS|FAIL|red)" $o 2>/dev/null | sed "s#.*/#$j #"; done
