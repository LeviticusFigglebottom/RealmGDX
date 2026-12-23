#!/bin/bash
# A player's place (SIM_CONTRACT §20.13, OP_P_PLACE): builds and runs tests/places_test.cpp, then runs it once with each
# planted fault and wants the check that looks at it to fail.
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" places_test >/dev/null || { echo "places: build FAILED"; exit 1; }
./build/linux/places_test || exit 1
rc=0
while read -r plant tag; do
  if ./build/linux/places_test --plant "$plant" | grep -q "^FAIL \[$tag\]"; then echo "planted $plant: caught by $tag"
  else echo "planted $plant: NOT caught by $tag"; rc=1; fi
done <<'P'
chunk neutral.no_chunk_without_a_place
reject valid.no_houses
orphan found.sworn_to_its_realm
lonely found.roads_both_ways
streets found.old_streets_stay
nameless found.named_and_written
unheard found.the_next_town_heard
need need.none_when_ready
hasty come.one_at_a_time
crowd come.never_more_than_the_houses
lie come.reason_is_true
untaxed realm.taxes_it
warm leave.cold_hearth
alone.no_hearth alone.no_hearth
alone.no_food alone.no_food
alone.no_safety alone.no_safety
alone.no_road alone.no_road
fed leave.hunger
peace raid.robbers_of_the_road_rob_it
late answer.what_they_dropped_comes_back
cold help.neighbours_he_stood_by
drift save.twenty_years_the_same
delta delta.round_trip
P
[ $rc = 0 ] && echo "places: every planted fault caught"
exit $rc
