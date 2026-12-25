#!/bin/bash
# move.sh <tree> <branch> <full sha> : puts a tree on a commit and has it imported again; refuses while a run is in it or waits for it
cd /home/user/w; t=$1; [ -d "$t" ] || { echo "no tree $t"; exit 1; }
for p in $(pgrep -f 'godot|\.sh'); do case "$(readlink /proc/$p/cwd)" in /home/user/w/$t|/home/user/w/$t/*) echo "REFUSED: $p runs in $t: $(tr '\0' ' ' </proc/$p/cmdline | cut -c1-120)"; exit 1;; esac; done
grep -l "\"/home/user/w/$t\"" q/*.json 2>/dev/null | head -3 | sed 's/^/REFUSED, waits: /' | grep . && exit 1
git -C /home/user/RealmGDX fetch -q origin "$2" || exit 1
rm -f $(git -C $t ls-files -o --exclude-standard | grep zz_gt3 | sed "s#^#$t/#")
git -C $t checkout -qf "$3" || exit 1; [ "$(git -C $t rev-parse HEAD)" = "$3" ] || { echo "NOT AT $3"; exit 1; }
rm -f tc_$t.log; echo "$t at ${3:0:9}"
