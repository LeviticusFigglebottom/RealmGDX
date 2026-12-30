#!/bin/bash
# grab.sh REQ TREE PRIO suites... : take a part only if nobody names it yet; import seeded from the newest built tree
cd /home/user/gt7; q=$1 t=$2; git -C ../hub fetch -q origin claude/cloud-hub; L=$(git -C ../hub ls-tree --name-only origin/claude/cloud-hub docs/cloud/gate/ | grep "RES_$q"); for f in $L; do case $f in *gt7*) ;; *) echo "THERE: $f"; git -C ../hub show origin/claude/cloud-hub:$f | grep -iE 'taken|come|waiting' | head -2 | cut -c1-300; [ -n "$FORCE" ] || exit 1;; esac; done
./taskpart.sh "$@" | tail -2 | cut -c1-330; s=$(ls -t ready | head -1); [ -d ../w/$t/game/.godot ] || cp -a ../w/$s/game/.godot ../w/$t/game/; (cd ../w/$s && git ls-files -o --exclude-standard game | grep -E '\.(import|uid)$' | grep -v zz_ | tar cf - -T - | tar xf - -C ../$t --skip-old-files)
