#!/bin/bash
# a suite that said its last word ("TEST x PASS|FAIL (..)") and has been silent for 6 minutes does not close: end MY process, say so in events.log
while sleep 60; do for L in $(find /home/user/gt/logs -name '*.log' -mmin +6 -mmin -60); do
 grep -qaE '^TEST \w+ (PASS|FAIL) \(' <(tail -3 $L) || continue
 for p in $(pgrep -f 'godot --headless'); do [ "$(readlink /proc/$p/fd/1)" = "$L" ] && { echo "$(date -u +%H:%M) HANG at exit after its last word: $(basename $L); ended by the guard" >> /home/user/gt/events.log; kill $p; }; done; done; done

