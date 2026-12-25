#!/bin/bash
# A player's place over the centuries (SIM_CONTRACT §20.19; docs/cloud/dg/CENTURIES.md): builds and runs
# tests/places_centuries_test.cpp, then runs the part it belongs to with each planted fault and wants its check to fail.
#   bash tests/places_centuries.sh                 the test (about a minute)
#   bash tests/places_centuries.sh --survey DIR    the long look: 6 presets, 6 seeds, 200 to 300 years, one file a run in
#                                                  DIR, then the bands of VISION 4.2 with and without a place (an hour or two)
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" places_centuries_test >/dev/null || { echo "places_centuries: build FAILED"; exit 1; }
T=./build/linux/places_centuries_test
if [ "$1" = --survey ]; then
  D=${2:?a directory for the runs}; mkdir -p "$D"
  { for p in ../data/config/presets/*.json; do p=$(basename "$p" .json)
      for s in 1 2 3 4; do echo "--survey $p $s 300 stay 6 2000 0 $p.$s.stay"; done
      for s in 5 6; do echo "--survey $p $s 200 gone 6 2000 0 $p.$s.gone"; echo "--survey $p $s 200 heir 6 2000 1 $p.$s.heir"
                       echo "--survey $p $s 200 killed 3 600 0 $p.$s.killed"; done
      for s in 1 2 3 4 5 6 7 8 9 10; do echo "--bands $p 200 $s bands.$p.$s"; done
    done; } | xargs -P"${JOBS:-2}" -I{} bash -c 'a=({}); n=${#a[@]}; '"$T"' "${a[@]:0:n-1}" > "'"$D"'/${a[n-1]}.txt" 2>&1'
  grep -L '^END.*nothing$' "$D"/*.stay.txt "$D"/*.gone.txt "$D"/*.heir.txt "$D"/*.killed.txt | sed 's/^/not whole: /'
  exit 0
fi
$T || exit 1
rc=0
while read -r plant part tag; do
  if $T --part "$part" --plant "$plant" | grep -q "^FAIL \[$tag\]"; then echo "planted $plant: caught by $tag"
  else echo "planted $plant: NOT caught by $tag"; rc=1; fi
done <<'P'
deserted life life.does_not_stand_empty
people life life.no_people_machine
store life life.no_food_machine
crowd life life.nobody_moves_in_unasked
untrue life life.they_leave_for_true_reasons
twice life safety.one_raid_one_victim
dangling life life.nothing_dangles
two_owners safety safety.one_owner
once fright fright.one_raid_is_sat_out
often fright fright.robbed_again_they_go
held fright fright.a_place_defended_is_kept
nowhere fright fright.not_to_a_worse_town
prize empty empty.no_prize_of_war
other_lord empty empty.held_with_the_next_town
court empty empty.no_court
turn.handed_on turn turn.handed_on
turn.founder_dies turn turn.founder_dies
turn.realm_falls turn turn.realm_falls
turn.neighbours_die turn turn.neighbours_die
threads same same.threads_1_equals_4
save same same.saved_and_played_on
delta same same.delta_and_played_on
P
[ $rc = 0 ] && echo "places_centuries: every planted fault caught"
exit $rc
