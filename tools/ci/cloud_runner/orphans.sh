#!/bin/bash
# orphans.sh TREE: takes away the seeded .import/.uid files (untracked only) whose source this commit does not have
cd /home/user/w/$1/game || exit 0; n=0; while IFS= read -r f; do s=${f%.import}; s=${s%.uid}; [ -e "$s" ] || { rm -f "$f"; n=$((n+1)); }; done < <(git ls-files -o --exclude-standard | grep -E '\.(import|uid)$'); echo "$1: $n left-over import notes removed"
