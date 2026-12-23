#!/bin/bash
# prep.sh SHA... : worktree and toolchain, one after another, only while there is memory for an import
exec 8>/home/user/gt/prep.lock; flock 8; cd /home/user/RealmGDX; for s in "$@"; do c=$(git rev-parse $s | cut -c1-8); [ -f /home/user/w/$c.ready ] && continue
 while [ $(free -m | awk 'NR==2{print $3}') -gt 10800 ]; do sleep 5; done
 [ -d /home/user/w/$c ] || git worktree add --detach /home/user/w/$c $s >/dev/null 2>&1
 (cd /home/user/w/$c && REALMGDX_CLOUD_CACHE=/home/user/.cache/realmgdx-cloud bash tools/ci/cloud_linux_toolchain.sh >/home/user/gt/logs/prepm_$c.log 2>&1 && touch /home/user/w/$c.ready); echo prep $c $?; done
