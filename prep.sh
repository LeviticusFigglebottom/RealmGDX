#!/bin/bash
# prep.sh tree : toolchain and import of one tree, one at a time. It asks for room (PREPWAIT); memguard gives it (PREPOK) and lets nobody else start meanwhile
cd /home/user/w; exec 8>/home/user/w/prep.lock; flock 8
rm -f PREPOK; touch PREPWAIT; until [ -e PREPOK ]; do sleep .3; done
: > tc_$1.part; rm -f PREPWAIT PREPOK
cd $1; REALMGDX_CLOUD_CACHE=/home/user/.cache/realmgdx-cloud bash tools/ci/cloud_linux_toolchain.sh > ../tc_$1.part 2>&1; mv ../tc_$1.part ../tc_$1.log
