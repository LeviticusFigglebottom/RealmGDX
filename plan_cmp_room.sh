#!/bin/bash
# old and new search lay countries 13 to 19; in the tree zb9, one after the other
cd /home/user/w/zb9 || exit 1
F="game/world/pois/bodies/poi_body.gd game/world/wild/places/valley_places.gd"
W=/home/user/w/cmp_room
echo "== NEW $(git rev-parse --short HEAD)"; $G --headless --path game --script res://tools/perf/plan_cmp.gd -- $W/new 13 19
git checkout -q bed0d7cd34c2a201d8f72696513d288430aab986 -- $F; echo "== OLD, the two files of bed0d7cd34c2a201d8f72696513d288430aab986: $(git diff --cached --name-only | tr '\n' ' ')"
$G --headless --path game --script res://tools/perf/plan_cmp.gd -- $W/old 13 19
git checkout -q 474d4878c7ffe0433a23ca69c69574c9b1850e05 -- $F; echo "== back: $(git status --short | grep -vcE '^\?\?') files differ"
echo "== diff"; diff -rq $W/old $W/new; d=$?; echo "diff exit $d"; ( cd $W; md5sum old/* new/*; wc -l new/* )
[ $d = 0 ] && [ $(ls $W/new | wc -l) -ge 7 ]
