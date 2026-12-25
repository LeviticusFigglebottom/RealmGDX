#!/bin/bash
# prepin.sh TREE NEWFULL ...: puts free trees on commits, then imports them one after the other
cd /home/user/gt10; L=()
while [ $# -gt 1 ]; do T=/home/user/w/$1; N=$2; shift 2
  ls -l /proc/[0-9]*/cwd 2>/dev/null | grep -q "$T/" && { echo "$T in use"; continue; }
  O=$(git -C $T rev-parse HEAD); git -C $T checkout -q -f --detach $N || continue
  rm -f state/ready_${O:0:8}; [ -L /home/user/w/${O:0:8} ] && rm /home/user/w/${O:0:8}
  [ -e /home/user/w/${N:0:8} ] || ln -s $T /home/user/w/${N:0:8}; L+=($N); echo "$T -> ${N:0:8}"
done
setsid nohup python3 prefetch.py ${L[@]} > logs/prefetch_$(date +%H%M).log 2>&1 < /dev/null &
