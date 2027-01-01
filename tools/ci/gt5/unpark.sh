#!/bin/bash
# the held jobs come back when at most one of the first ones still waits to start
cd /home/user/gt; while [ $(( $(ls q | grep -c '^00_') - $(pgrep -f 'godot --headless' | while read p; do readlink /proc/$p/cwd; done | grep -c 0110c22a) )) -gt 1 ]; do sleep 5; done; mv park2/*.json q/; echo "$(date -u +%H:%M) GREEN runner unparked" >> events.log
