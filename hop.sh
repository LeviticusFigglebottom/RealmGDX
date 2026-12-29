#!/bin/bash
# hop.sh <tree> <full sha>: a tree on a newer commit of its branch while jobs WAIT in it (none may run). Imported anew only if classes or new resources came in.
cd /home/user/w; t=$1; git -C $t cat-file -e $2 || { echo "FETCH FIRST: $2"; exit 1; }; for p in $(pgrep -x godot); do case "$(readlink /proc/$p/cwd)" in /home/user/w/$t*) echo "REFUSED: $p runs"; exit 1;; esac; done
o=$(git -C $t rev-parse HEAD); mv tc_$t.log tc_$t.hop || exit 1
git -C $t checkout -qf $2 || { mv tc_$t.hop tc_$t.log; exit 1; }
m=$(git -C $t diff --name-only --diff-filter=A $o $2 -- game | grep -vE '\.(md|json|uid|import|gd)$'; git -C $t diff -G'^class_name ' --name-only $o $2 -- game; git -C $t diff --name-only $o $2 | grep -E '\.(png|glb|ogg|wav|svg|tscn|tres|res|cpp|h|gdextension|godot)$')
if [ -n "$m" ]; then echo "imports anew:" $m; rm tc_$t.hop; (nohup setsid ./prep.sh $t >/dev/null 2>&1 &); else mv tc_$t.hop tc_$t.log; echo "$t at ${2:0:9}, no import needed"; fi
