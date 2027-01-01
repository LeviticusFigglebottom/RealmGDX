#!/bin/bash
grep -qx "$1" /home/user/gt7/dropped_trees 2>/dev/null && exit 0
# build.sh TREE: toolchain, then mark ready
exec 8>/home/user/gt7/build.lock; flock 8; echo 1 > /home/user/gt7/max; trap "rm -f /home/user/gt7/max" EXIT
while [ $(ls /home/user/gt7/jobs/*.run 2>/dev/null | wc -l) -gt 1 ] && [ $(awk "/MemAvailable/{print int(\$2/1024)}" /proc/meminfo) -lt 8300 ]; do sleep 3; done
[ -f /home/user/w/$1/tools/ci/cloud_linux_toolchain.sh ] || exit 0
/home/user/gt7/orphans.sh $1 >> /home/user/logs/orphans.log; cd /home/user/w/$1 && REALMGDX_CLOUD_CACHE=/home/user/.cache/realmgdx-cloud bash tools/ci/cloud_linux_toolchain.sh > /home/user/logs/tc_$1.log 2>&1 && touch /home/user/gt7/ready/$1 || echo "BUILD FAILED $1" >> /home/user/logs/build_fail
