#!/bin/bash
# who.sh old|new : the recipe of 1225_180732_perf-laps, in the runner's worktree
D=/home/user/gt/la; rm -rf /home/user/gt/la; mkdir -p $D/out $D/s $D/p
T=game/tools/perf/long_ride.gd; cp $T $D/long_ride.orig
sed -i 's/^\(\t*\)root\.get_texture()\.get_image()\.save_png(_out\.path_join("helped/\1if DisplayServer.get_name() != "headless": root.get_texture().get_image().save_png(_out.path_join("helped/' $T; git diff --stat -- $T
(sleep 45; grep -q "Parse Error" $D/log.txt && pkill -f "saves-root=$D/s") & REALM_REGION=1 timeout 1500 $G --headless --path game --script res://tools/perf/long_ride.gd -- normalprio out=$D/out --saves-root=$D/s --prefs-dir=$D/p minutes=7 tour=1 parts=1 long=60 > $D/log.txt 2>&1; r=$?; cp $D/long_ride.orig $T
echo "exit $r; script errors in the log: $(grep -c '^ *SCRIPT ERR'OR $D/log.txt)"; grep -m3 -A1 '^ *SCRIPT ERROR' $D/log.txt
grep -a -m5 -A2 'Parse Error' $D/log.txt; grep -aE '^\s*(LAP|LEG)' $D/log.txt | cut -c1-900; echo '--- the first 12 WHO lines'; grep -aE -m12 '^\s*WHO' $D/log.txt | cut -c1-900; exit $r
