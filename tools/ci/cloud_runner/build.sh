#!/bin/bash
grep -qx "$1" /home/user/gt7/dropped_trees 2>/dev/null && exit 0
# build.sh TREE: toolchain, then mark ready
exec 8>/home/user/gt7/build.lock; flock 8; echo 2 > /home/user/gt7/max; trap "rm -f /home/user/gt7/max" EXIT
[ -f /home/user/w/$1/tools/ci/cloud_linux_toolchain.sh ] || exit 0
cd /home/user/w/$1 && REALMGDX_CLOUD_CACHE=/home/user/.cache/realmgdx-cloud bash tools/ci/cloud_linux_toolchain.sh > /home/user/logs/tc_$1.log 2>&1 && touch /home/user/gt7/ready/$1 || echo "BUILD FAILED $1" >> /home/user/logs/build_fail
