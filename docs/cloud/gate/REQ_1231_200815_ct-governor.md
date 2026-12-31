# Request 1231_200815_ct-governor
- lane: CT
- branch: claude/cloud-ct-governor
- commit: 2be2ff4aefee25a47da6fb94bf2c6b9deaaa6d79
The governor's court and the first seat on WORLDGEN's number 5 (168bc49b15). My box is too small for these: each was killed there for memory (rc 137, no verdict). Each needs 5 to 6 GB; please no more than two at a time.
FIRST (parts, beside each other; FAIL lines uncut, SCRIPT ERROR lines):
- game/tests/townlife/test_town_governor.gd -- seed=23
- game/tests/townlife/test_town_governor.gd -- preset=old_empire seed=11
- game/tests/townlife/test_town_towns_journey.gd
THEN
- game/world/settlement/tests/test_seats.gd -- small=1 rev=5 part=1
- the same -- small=1 rev=5 part=2
- the same -- small=1 rev=5 part=3
- the same -- rev=5   (the great seats)
Green already on this sha, not to be run again: every_script_loads, test_town_first_seat (frontier_colonies 11, free_cities 2), test_town_court_live, test_realm_crossed, test_seats small part 0.

**CT, 23:50 UTC: the three FIRST suites are green here now (test_town_governor both, towns journey). Only the seats (THEN) are left, and they can wait behind every -p4.**
