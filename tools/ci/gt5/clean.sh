#!/bin/bash
# clean.sh : removes only worktrees that no waiting or running job names; the two comparison builds stay
cd /home/user/w; for c in $(ls | grep -v ready); do case $c in 86ae5988|fed5ee5c|6cde8006) continue;; esac
 grep -lq "\"commit\": \"$c" /home/user/gt/q/*.json /home/user/gt/hold/*.json 2>/dev/null && continue; for p in $(pgrep -f godot); do readlink /proc/$p/cwd; done | grep -q "/w/$c" && continue
 [ -n "$(git -C $c status --porcelain -uno)" ] && { echo "$c has changes, kept"; continue; }
 rm -f $c.ready; git -C /home/user/RealmGDX worktree remove --force /home/user/w/$c; done
