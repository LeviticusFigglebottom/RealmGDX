#!/bin/bash
# dispatcher: jobs/<order>_<prefix>.<part> is one shell file. "#wt=<name>" waits for <name>.ready, "#gb=<n>" is its reckoned peak.
# At most SLOTS jobs, at most GBMAX reckoned GB, at most two games with a prefix u*, one job "#solo" of a kind at a time.
cd /home/user/gt8; mkdir -p jobs running done logs
exec 8>disp.lock; flock -n 8 || exit 0
gb(){ sed -n 's/^#gb=//p' "$1" 2>/dev/null | head -1; }
while :; do
 n=$(ls running | wc -l); s=$(cat SLOTS); mx=$(cat GBMAX); av=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo); pick=
 if [ "$n" -lt "$s" ] && [ "$av" -gt 4000 ]; then
  used=0; for r in $(ls running); do g=$(gb running/$r); used=$(awk -v a=$used -v b=${g:-3.5} 'BEGIN{print a+b}'); done
  nu=$(ls running | grep -c '^u')
  for j in $(ls jobs | sort); do
   w=$(sed -n 's/^#wt=//p' jobs/$j | head -1); [ -n "$w" ] && [ ! -f $w.ready ] && continue
   case ${j#*_} in u*) [ $nu -ge 2 ] && continue;; esac
   grep -q '^#solo' jobs/$j && grep -lq '^#solo' running/* 2>/dev/null && continue
   g=$(gb jobs/$j); [ "$(awk -v a=$used -v b=${g:-3.5} -v m=$mx 'BEGIN{print (a+b<=m)}')" = 1 ] || { [[ $j == 0000* ]] && break; awk -v g=${g:-0} "BEGIN{exit !(g>=8)}" && break; continue; }
   pick=$j; break
  done
  if [ -n "$pick" ]; then
   name=${pick#*_}; mv jobs/$pick running/$name
   ( exec 8>&-; t=$(date +%s); XDG_DATA_HOME=$(mktemp -d /home/user/gt8/xdg.XXXX); export XDG_DATA_HOME
     bash running/$name > logs/$name.log 2>&1; rc=$?
     if [ $rc = 137 ] && [ ! -e killed.$name ] && ! grep -q 'sw.sh' running/$name; then touch killed.$name; sed 's/^#gb=.*/#gb=8/' running/$name > jobs/0002_$name; rm -rf "$XDG_DATA_HOME"; rm running/$name; exit; fi
     echo "rc=$rc secs=$(( $(date +%s)-t )) se=$(grep -c '^SCRIPT ERROR:' logs/$name.log) leak=$(grep -ciE 'orphan|leaked' logs/$name.log)" > done/$name
     rm -rf "$XDG_DATA_HOME"; rm running/$name ) &
   sleep 3; continue
  fi
 fi
 sleep 3
done
