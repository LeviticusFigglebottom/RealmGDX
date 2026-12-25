#!/bin/bash
# swap.sh TREE NEWFULL : scripts-only move of a free tree; drops the names it had, marks the new one ready
cd /home/user/gt10; T=/home/user/w/$1; N=$2; O=$(git -C $T rev-parse HEAD)
if ls -l /proc/[0-9]*/cwd 2>/dev/null | grep -q "$T/"; then echo "in use"; exit 1; fi
git -C $T checkout -q -f --detach $N || exit 1
rm -f state/ready_${O:0:8}; [ -L /home/user/w/${O:0:8} ] && rm /home/user/w/${O:0:8}
[ -e /home/user/w/${N:0:8} ] || ln -s $T /home/user/w/${N:0:8}
[ "$(git -C /home/user/w/${N:0:8} rev-parse HEAD)" = "$N" ] && touch state/ready_${N:0:8} && echo ok
