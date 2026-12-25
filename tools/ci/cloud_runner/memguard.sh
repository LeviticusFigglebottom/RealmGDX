#!/bin/bash
# memguard.sh : pauses the youngest of the strands while all games together hold more than 12.9 GB (only my own ways games)
s=""
while pgrep -f gt6_ways.gd >/dev/null; do
  t=$(ps -eo rss=,args= | grep -a '[g]odot --headless' | awk '{a+=$1} END{print int(a/1000)}')
  if [ -z "$s" ] && [ "$t" -gt 12900 ]; then s=$(ps -eo etimes=,pid=,args= | grep -a '[g]odot --headless.*gt6_ways' | sort -n | head -1 | awk '{print $2}'); kill -STOP $s; echo "$(date -u +%T) $t MB: paused $s"
  elif [ -n "$s" ] && { [ "$t" -lt 12300 ] || ! kill -0 $s 2>/dev/null; }; then kill -CONT $s 2>/dev/null; echo "$(date -u +%T) $t MB: goes on $s"; s=""; fi
  sleep 1
done; [ -n "$s" ] && kill -CONT $s
