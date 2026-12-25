#!/bin/bash
# the recipe of 1225_132533_perf-marks2, in the runner's worktree
D=/home/user/gt/mr; mkdir -p $D/out $D/s $D/p
T=game/tools/perf/long_ride.gd; cp $T $D/long_ride.orig
sed -i 's/^\(\t*\)root\.get_texture()\.get_image()\.save_png(_out\.path_join("helped/\1if DisplayServer.get_name() != "headless": root.get_texture().get_image().save_png(_out.path_join("helped/' $T; git diff --stat -- $T
REALM_REGION=1 timeout 3600 $G --headless --path game --script res://tools/perf/long_ride.gd -- normalprio out=$D/out --saves-root=$D/s --prefs-dir=$D/p minutes=12 tour=1 parts=1 long=60 > $D/log.txt 2>&1; r=$?; cp $D/long_ride.orig $T
echo "exit $r"; echo "SCRIPT ERROR lines: $(grep -c '^ *SCRIPT ERROR' $D/log.txt)"
python3 - $D/log.txt <<'P'
import re,sys
t=open(sys.argv[1],errors='replace').read().splitlines(); n=0
ms=lambda l:max([float(x) for x in re.findall(r'([0-9.]+) ?ms',l)] or [0])
for l in t:
    if l.lstrip().startswith('ZZ'):
        if ms(l)>=25 and n<150: n+=1; print(l[:400])
    elif 'LONG' in l and ms(l)>=120: print(l[:400])
    elif re.match(r'\s*LEG',l): print(l[:400])
P
exit $r
