#!/bin/bash
# open requests; "mine" = z*, one*, or a branch of claude/one, its feeder, pc-one-*, cloud-*
cd /home/user/hub/docs/cloud/gate; for r in $(ls REQ_*|sort); do n=${r#REQ_}; [ -f RES_$n ] && continue; grep -q "\"${n%.md}\"" /home/user/gt7/desc.json && continue
b=$(grep -m1 -i 'branch:' $r | grep -oE 'claude/[A-Za-z0-9_-]+' | head -1); [ -z "$b" ] && b=$(grep -oE 'claude/[A-Za-z0-9_-]+' $r|head -1)
l=$(echo $n | cut -d_ -f3-); k=other; case "$l" in z*|one*) k=MINE;; esac; case "$b" in claude/pc-playtest3|claude/prod-motion-shoulders|claude/prod-weapons-aim|claude/prod-ui-player-words|claude/prod-slopes-keep|claude/prod-motion-stand|claude/prod-ui-compass|claude/one|claude/pc-one-*|claude/cloud-*) k=MINE;; esac
echo "$k $n $b"; done
