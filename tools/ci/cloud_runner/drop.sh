#!/bin/bash
# drop.sh SHA8... : removes worktrees that no game runs in and no waiting row needs
cd /home/user/gt6
for t in "$@"; do
  u=0; for p in $(pgrep godot; pgrep -f cloud_linux_toolchain); do readlink /proc/$p/cwd | grep -q "/w/$t" && u=1; done
  python3 - $t <<'P' || u=1
import json,sys
r={json.loads(l)['id'] for l in open('results.jsonl')}
sys.exit(any(json.loads(l)['commit'].startswith(sys.argv[1]) and json.loads(l)['id'] not in r for l in open('jobs.jsonl')))
P
  [ $u = 1 ] && { echo "KEPT $t: in use"; continue; }
  git -C /home/user/RealmGDX worktree remove --force /home/user/w/$t; rm -f state/ready_$t; echo "dropped $t"
done
