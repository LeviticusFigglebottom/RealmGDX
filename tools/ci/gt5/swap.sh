#!/bin/bash
cd /home/user/gt; for i in $(seq 900); do [ -z "$(ls q)" ] && break; sleep 4; done
[ -n "$(ls q)" ] && { echo "$(date -u +%H:%M) SWAP FAILED, still running" >> events.log; mv swap/*.json q/; exit 1; }
sleep 8; kill "$1"; sleep 1; mv runner_new.py runner.py; mv swap/*.json q/
setsid nohup python3 runner.py >> logs/runner.out 2>&1 < /dev/null & 
echo "$(date -u +%H:%M) GREEN runner changed" >> /home/user/gt/events.log
