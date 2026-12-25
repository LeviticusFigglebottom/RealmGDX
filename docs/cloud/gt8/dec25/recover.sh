#!/bin/bash
# after a restart of the box: what ran goes back to the front, the dispatcher starts again
cd /home/user/gt8; pgrep -x disp.sh >/dev/null && { echo runs already; exit; }
for j in $(ls running); do echo "again: $j"; case $j in *toolchain) o=00000;; *) o=0001;; esac; mv running/$j jobs/${o}_$j; done
rm -rf xdg.????; rm -f /home/user/w/hub/.git/index.lock; echo 4 > SLOTS; pgrep -f 'timeout|sleep' >/dev/null
nohup setsid ./disp.sh > disp.log 2>&1 & sleep 4; ls /home/user/gt8/running
