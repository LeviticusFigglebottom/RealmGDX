#!/bin/bash
# wait.sh N : until N new results, or a FAIL, or 25 minutes
Q=$(dirname $(readlink -f $0)); touch $Q/results.txt; a=$(wc -l < $Q/results.txt); t=$SECONDS
while :; do n=$(wc -l < $Q/results.txt); new=$(tail -n +$((a+1)) $Q/results.txt); [ $((n-a)) -ge $1 ] && break; echo "$new" | grep -q FAIL && break; [ $((SECONDS-t)) -gt 1500 ] && break; sleep 5; done
echo "$new"; cat $Q/running.txt
