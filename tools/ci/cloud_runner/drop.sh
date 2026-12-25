#!/bin/bash
# drop.sh TREE... : remove worktrees of mine that no waiting job names
cd /home/user/gt7; for t in "$@"; do grep -lE "\"(tree|base)\": \"$t\"" jobs/*.json jobs/*.run >/dev/null 2>&1 && { echo "$t still needed"; continue; }; echo $t >> dropped_trees; rm -f ready/$t; sed -i "/^$t\$/d" tobuild; nice -n 15 git -C /home/user/RealmGDX worktree remove --force /home/user/w/$t; done
