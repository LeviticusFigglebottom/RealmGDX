#!/bin/bash
# dispatcher: jobs/<prio>_<name> holds one shell command line set; SLOTS file = max jobs
cd /home/user/gt8; mkdir -p jobs running done logs
exec 8>disp.lock; flock -n 8 || exit 0
while :; do
 n=$(ls running | wc -l); s=$(cat SLOTS); av=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo)
 if [ "$n" -lt "$s" ] && [ "$av" -gt 5000 ]; then
  j=$(ls jobs | sort | head -1)
  if [ -n "$j" ]; then
   name=${j#*_}; mv jobs/$j running/$name
   ( exec 8>&-; t=$(date +%s); XDG_DATA_HOME=$(mktemp -d /home/user/gt8/xdg.XXXX); export XDG_DATA_HOME
     bash running/$name > logs/$name.log 2>&1; rc=$?
     echo "rc=$rc secs=$(( $(date +%s)-t )) se=$(grep -c 'SCRIPT ERROR:' logs/$name.log) leak=$(grep -ciE 'orphan|leaked' logs/$name.log)" > done/$name
     rm -rf "$XDG_DATA_HOME"; rm running/$name ) &
   sleep 4; continue
  fi
 fi
 sleep 3
done
