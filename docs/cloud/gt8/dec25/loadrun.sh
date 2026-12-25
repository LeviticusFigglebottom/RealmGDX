#!/bin/bash
# loadrun.sh <wt> <name>: one run of load_names with a fresh folder
D=/home/user/gt8/ld/$2; rm -rf $D; mkdir -p $D/s $D/p $D/x; cd /home/user/w/$1
XDG_DATA_HOME=$D/x REALM_REGION=1 /home/user/gt8/alone.sh timeout -k 10 900 /home/user/.cache/realmgdx-cloud/godot/godot --headless --path game --script res://tools/perf/load_names.gd -- normalprio --saves-root=$D/s --prefs-dir=$D/p; rc=$?
du -sh $D/x | cut -f1; find $D/x -name '*.bin' | sed "s,$D/x,," | head -20; rm -rf $D; exit $rc
