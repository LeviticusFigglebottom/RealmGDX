#!/bin/bash
# requeue.sh 'job id' : stops my own game of that job; no row; it waits again
cd /home/user/gt10; ID="$1"; IFS='|' read -r R C S A T <<< "$ID"
for p in $(pgrep -f "/$S\.gd"); do case $(readlink /proc/$p/cwd) in */$C*|"$(readlink -f /home/user/w/$C)"*) kill $p; echo stopped $p;; esac; done
for i in $(seq 30); do grep -qF "\"id\": \"$ID\"" results.jsonl && break; sleep 1; done; sleep 2
grep -vF "\"id\": \"$ID\"" results.jsonl > results.t && mv results.t results.jsonl; python3 runner.py "$R" | tail -1
