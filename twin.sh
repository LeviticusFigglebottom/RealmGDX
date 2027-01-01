#!/bin/bash
# twin.sh <from> <to>: a tree whose difference to <from> is scripts only (no class_name, no scene, no native code) takes over its import and its built libraries
cd /home/user/w; until grep -qs 'native smoke OK' tc_$1.log; do [ -e tc_$1.log ] && { echo "$1 failed"; exit 1; }; sleep 1; done
m=$(git -C $2 diff --name-only $(git -C $1 rev-parse HEAD) HEAD | grep -vE '\.(gd|gdshader|uid|md|json|ps1|py|sh)$'; git -C $2 diff -G'^class_name ' --name-only $(git -C $1 rev-parse HEAD) HEAD); [ -z "$m" ] || { echo "NOT TWINS:" $(echo $m | cut -c1-200); exit 1; }
rm -rf $2/game/.godot; cp -a $1/game/.godot $2/game/.godot && cp -a $1/game/bin/*.so $2/game/bin/ && cp tc_$1.log tc_$2.log && echo "$2 takes over $1"
