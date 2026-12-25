#!/bin/bash
# prints the watcher output, reds of newly ended parts, bot counts, open requests
cat "$1"; cd /home/user/gt8
for f in $(grep '^DONE' "$1" | awk '{print $2}'); do grep -E '\[FAIL|FAIL:|FAIL [A-Z]|CHECK FAIL|SCRIPT ERR|SUMMARY|BOT_FAULT|PLAY_FAIL|RESULT' logs/$f.log | grep -v ^BOT_ROW | cut -c1-500 | head -14 | sed "s/^/$f: /"; done
for f in $(ls running); do echo "RUN $f rows $(grep -cE '^(BOT|PLAY)_ROW' logs/$f.log)"; done
cd /home/user/w/hub/docs/cloud/gate; for f in REQ_*; do [ -f RES_${f#REQ_} ] || echo OPEN $f; done
#grep -lE 'claude/(prod-slopes-keep|prod-motion-stand|prod-ui-compass)' REQ_* | while read f; do [ -f RES_${f#REQ_} ] && echo "PRIO taken $f" || echo "PRIO OPEN $f"; done
