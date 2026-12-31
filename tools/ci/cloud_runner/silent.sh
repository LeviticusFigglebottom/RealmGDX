#!/bin/bash
# one line for each running game whose log ends in a SCRIPT ERROR and has not grown for four minutes
cd /home/user/gt6; declare -A told
while true; do sleep 60
  for f in $(find logs -name '1*.log' -mmin -60 -mmin +4); do
    [ -n "${told[$f]}" ] && continue; fuser -s $f 2>/dev/null || ls -l /proc/[0-9]*/fd/1 2>/dev/null | grep -q "$(basename "$f")" || continue
    tail -n 8 "$f" | grep -q 'SCRIPT ERROR' && { echo "SILENT after a SCRIPT ERROR: $f"; told[$f]=1; }
  done
done
