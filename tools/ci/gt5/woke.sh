#!/bin/bash
# woke.sh TASKOUT : what woke the watcher, the requests it names, failing lines of reds
cat "$1" | cut -c1-600; cd /home/user/hub
for n in $(grep -oP 'OPEN \K\S+' "$1"); do git show origin/claude/cloud-hub:docs/cloud/gate/REQ_$n.md | cut -c1-1500; done
cd /home/user/gt; grep -oE 'RED .*' "$1" | sort -u | awk '{print $2"__"$3}' | while read f; do echo "== $f"; grep -aE 'FAIL|SCRIPT ERR|Parse Err' logs/${f:0:200}.log | cut -c1-500 | sort -u | head -15; tail -n 2 logs/$f.log | cut -c1-300; done
echo; echo RUNNING; pgrep -fa -- '--script' | grep -v bash | sed 's/.*script//'; echo "queue $(ls q | wc -l) hold $(ls hold | wc -l)"; free -m | sed -n 2p; df -h / | tail -1
