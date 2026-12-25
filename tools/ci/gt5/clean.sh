#!/bin/bash
# clean.sh : removes only worktrees that no waiting or running job names
cd /home/user/w; for r in *; do c=${r%.ready}; [ -d $c ] || continue; grep -lq "\"commit\": \"$c" /home/user/gt/q/*.json 2>/dev/null && continue; pgrep -f "w/$c" >/dev/null && continue; rm -f $c.ready; git -C /home/user/RealmGDX worktree remove --force /home/user/w/$c; done >/dev/null 2>&1
