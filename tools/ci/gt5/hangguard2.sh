#!/bin/bash
# a suite whose log has a SCRIPT ERROR and has been silent for 8 minutes hangs: end MY process
while sleep 60; do for L in $(find /home/user/gt/logs -name '*.log' -mmin +8 -mmin -90); do
 grep -qaE 'SCRIPT ERROR' "$L" || continue
 for p in $(pgrep -f 'godot --headless'); do [ "$(readlink /proc/$p/fd/1)" = "$L" ] && { echo "$(date -u +%H:%M) HANG after a SCRIPT ERROR, 8 silent minutes: $(basename $L); ended by the guard" >> /home/user/gt/events.log; kill $p; }; done; done; done
