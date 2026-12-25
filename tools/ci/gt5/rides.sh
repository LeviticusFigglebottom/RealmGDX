#!/bin/bash
# rides.sh new|old : the recipe of 1225_151612_perf-rides
D=/home/user/gt/ri/$1; mkdir -p $D/out $D/s $D/p
T=game/tools/perf/long_ride.gd; cp $T $D/long_ride.orig
sed -i 's/^\(\t*\)root\.get_texture()\.get_image()\.save_png(_out\.path_join("helped/\1if DisplayServer.get_name() != "headless": root.get_texture().get_image().save_png(_out.path_join("helped/' $T; git diff --stat -- $T
REALM_REGION=1 timeout 3600 $G --headless --max-fps 40 --path game --script res://tools/perf/long_ride.gd -- normalprio out=$D/out --saves-root=$D/s --prefs-dir=$D/p minutes=8 tour=1 parts=1 long=60 > $D/log.txt 2>&1; r=$?; cp $D/long_ride.orig $T
echo "exit $r"; echo "SCRIPT ERROR lines: $(grep -c '^ *SCRIPT ERROR' $D/log.txt)"; grep -m3 -A1 '^ *SCRIPT ERROR' $D/log.txt
grep -aE '^\s*(FN|MINUTE|LEG)|region settlement|LONG RIDE seed' $D/log.txt | cut -c1-600; exit $r
