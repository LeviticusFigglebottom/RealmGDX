#!/bin/bash
# g.sh <worktree> <timeout> <res path or suite name> [-- args]; EXTRA= engine flags before --path
while [ ! -f /home/user/gt8/$1.ready ]; do sleep 2; done
cd /home/user/w/$1 || exit 99; to=$2; p=$3; shift 3
case $p in */*) ;; *) p=$(cd game && find . -name "$p.gd" -not -path './.godot/*' | head -1 | sed 's#^\./##');; esac
[ -n "$p" ] || { echo NO_SUCH_SUITE; exit 98; }
[ -z "$ASCI" ] && grep -qE '^##.*--headless +--fixed-fps 60 ' game/$p && EXTRA='--fixed-fps 60'
timeout -k 10 $to /home/user/.cache/realmgdx-cloud/godot/godot --headless $EXTRA --path game --script res://$p "$@"
