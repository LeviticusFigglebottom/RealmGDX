#!/bin/bash
# core.sh HAND suite... : a hand of the core list nobody has answered, on batch 10's head
cd /home/user/gt; H=$1; shift; Q=1225_182733_z-b10-gate; N=1225_182733_z-b10-core${H}_gt5; C=${SHA:-2671836802}
python3 add.py $N "$@" --from=$Q --commit=$C --new --prio=6 --timeout=2700 --mem=$(printf '%s:4.3,' "$@" | sed 's/,$//') 2>&1 | grep -E 'NOT|LOST'
mv hold/*_${N}__*.json q/ 2>/dev/null; ls q | grep -c $N
