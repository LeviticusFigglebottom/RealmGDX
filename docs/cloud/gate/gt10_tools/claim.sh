#!/bin/bash
# claim.sh REQ BRANCH FULLSHA PRIO suites... : name in the RES page and enter; repeats a red once
cd /home/user/gt10; R=$1; B=$2; C=$3; P=$4; shift 4; Q=${R}_gt10; L=$(for x in "$@"; do echo -n "${x%% ;;*}, "; done)
echo "**Taken by GT10, $(date -u +%H:%M) UTC: ${L%, }.** What is not named here is free." >> notes/$Q.md
CHAIN="${CH-again}" python3 add.py $Q $B $C $P "$@"; python3 runner.py $Q; tail -1 logs/runner.log 2>/dev/null
