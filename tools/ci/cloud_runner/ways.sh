#!/bin/bash
# ways.sh FROM TO : journeys FROM..TO-1 begun and saved by OLD, read by OLD and by NEW, laid side by side
export GT6_FROM=$1 GT6_TO=$2; G=/home/user/.cache/realmgdx-cloud/godot/godot; O=/home/user/w/9a202aef; N=/home/user/w/26718368; S=$N/tools/save_audit/released/gt6_ways.gd; W=/home/user/gt6/ways/w_$1; mkdir -p $W; X=$XDG_DATA_HOME
echo "== OLD 9a202aef, journeys $1 to $(($2-1))"; mkdir -p $X/old $X/new; (cd $O && XDG_DATA_HOME=$X/old $G --headless --path game --script $S -- $W old save); echo "rc $?"
echo "== NEW 26718368"; (cd $N && XDG_DATA_HOME=$X/new $G --headless --path game --script $S -- $W new); echo "rc $?"
echo "== compare"; python3 $N/tools/save_audit/released/compare_countries.py $W/old.json $W/new.json; r=$?; echo "compare rc $r"; exit $r
