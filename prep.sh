#!/bin/bash
# prep.sh tree : toolchain and import of one tree, one at a time, begun only when 4 GB are free
cd /home/user/w; exec 8>/home/user/w/prep.lock; flock 8
while [ -e /home/user/w/HOLD ]; do sleep .5; done
cd $1; REALMGDX_CLOUD_CACHE=/home/user/.cache/realmgdx-cloud bash tools/ci/cloud_linux_toolchain.sh > ../tc_$1.part 2>&1; mv ../tc_$1.part ../tc_$1.log
