# Request 1223_030604_weapons-ways
- lane: weapons-ways
- branch: claude/fix-barrow-stone
- commit: 143437a97ee34d3351ddbab09584c08b36123ac4
- suites: test_barrow_ways_round test_barrow_nowhere_safe and the barrow's suites, see notes

The hero's room of the barrow: the leader could not come round the bier (your seed-11 probe, thank you: it settled it).
The island he lies on now runs 20 voxels farther, so that there is ground behind the stone.

A. On this commit: `res://world/dungeons/tests/test_barrow_ways_round.gd` (new; expected 3 green) and
   `res://scenes/valley/tests/test_barrow_nowhere_safe.gd` twice, `-- seed=11` and `-- seed=42` (expected 2 green each).
B. The same new test_barrow_ways_round.gd copied over a62d002e (scratch checkout): WR1 and WR2 are EXPECTED RED there.
   If they are green, say so: then the cause is another one. Print the whole output of A and B.
C. The suites that read the barrow's shape, on this commit: every test under game/world/dungeons/tests with "barrow" or
   "ws8" in its name, test_dungeon_space, test_way_back, and in scenes/valley/tests: test_barrow_end, test_barrow_keeps_him,
   test_barrow_mouth, test_foes_come, test_every_foe_hurts, test_ws8_valley_dungeon_combat, test_ws8b_valley_barrow, and
   the hero's room's swim or water tests if a grep for "dais" or "reliquary" in test_*.gd names any. A red one: run it on
   a62d002e too and say whether it was red there (ws8_dungeon_occupants W3 and foes_come FC6 were).
Playtest waits for this: before the wayfarer runs, please.
