#!/bin/bash
# q.sh TREE LOGDIR JOBS suite... : each suite's script is found by name; own user folder each; --fixed-fps by its usage line; a summary line per suite
T=$1; L=$2; J=$3; shift 3; mkdir -p $L; export T L
one(){ n=$1; arg=; case $n in *:*) arg=${n#*:}; n=${n%%:*};; esac
 f=$(cd $T && git ls-files "game/*test_$n.gd" | head -1); [ -n "$f" ] || { echo "$n NOFILE" | tee -a $L/sum.txt; return; }
 fps=$(head -n 80 $T/$f | grep '^##' | grep -F "$(basename $f)" | grep -oE -- '--fixed-fps +[0-9]+' | head -1)
 d=$(mktemp -d /tmp/xdg.XXXX); t0=$(date +%s); lg=$L/$n${arg:+_$(echo $arg|tr -c 'a-zA-Z0-9\n' _)}.log
 if [[ $arg == *=* ]]; then export ${arg?}; arg=; fi
 XDG_DATA_HOME=$d timeout ${TMO:-3000} /home/user/.cache/realmgdx-cloud/godot/godot --headless $fps --path $T/game --script res://${f#game/} ${arg:+-- $arg} > $lg 2>&1; r=$?
 rm -rf $d; echo "$(date +%H:%M) $n${arg:+:$arg} exit=$r $(( $(date +%s)-t0 ))s SE=$(grep -c 'SCRIPT ERROR' $lg) FAILrows=$(grep -cE '(^| )FAIL([ :]|$)|\[FAIL\]|^ *not ok' $lg)" | tee -a $L/sum.txt; }
export -f one; printf '%s\n' "$@" | xargs -P $J -I{} bash -c 'one "{}"'
