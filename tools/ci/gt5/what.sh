#!/bin/bash
# what.sh TASKOUT : what woke the watcher, and the failing lines of the newest reds
cat "$1"; cd /home/user/gt; date -u; grep -oE 'RED .*' "$1" | sort -u | awk '{print $2"__"$3}' | while read f; do echo "== $f"; grep -E 'FAIL|SCRIPT ERR|Parse Err' logs/$f.log | cut -c1-500 | sort -u | head -15; tail -2 logs/$f.log | cut -c1-300; done
pgrep -fa -- '--script' | grep -v bash | sed 's/.*script//'; ls q | wc -l; free -m | sed -n 2p
