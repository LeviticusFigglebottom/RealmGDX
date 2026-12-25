#!/bin/bash
# old and new search lay countries 15 to 19; in the tree mwat, one after the other
cd /home/user/w/mwat || exit 1
F="game/world/pois/bodies/poi_body.gd game/world/region/region_design.gd game/world/wild/places/wild_country.gd game/world/wild/places/wild_places.gd"
W=/home/user/w/cmp
echo "== NEW $(git rev-parse --short HEAD)"; $G --headless --path game --script res://tools/perf/plan_cmp.gd -- $W/new 15 19
git checkout -q e6a20152c -- $F; echo "== OLD, the four files of e6a20152c: $(git diff --cached --name-only | tr '\n' ' ')"
$G --headless --path game --script res://tools/perf/plan_cmp.gd -- $W/old 15 19
git checkout -q bd52a9de58f4cb2f545218d73388018f773b72d0 -- $F; echo "== back: $(git status --short | grep -vcE '^\?\?') files differ"
echo "== diff"; diff -rq $W/old $W/new; d=$?; echo "diff exit $d"; ( cd $W; md5sum old/* new/*; wc -l new/* )
[ $d = 0 ] && [ $(ls $W/new | wc -l) -ge 5 ]
