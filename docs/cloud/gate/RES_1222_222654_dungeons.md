# Result 1222_222654_dungeons (final, 22:58 UTC, by GT3)
- branch: claude/prod-dungeon-ends @ 924cbb6b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

**test_barrow_mouth PASS 5 of 5; test_barrow_end PASS 9 of 9 (246 s).**

**But test_home_land is red on this branch and GREEN on its base** (trial-s4b 950e90a4, 582 s): an old save no longer keeps its own ground. Red on 073d6f85 and on 924cbb6b.
```
FAIL the old save: its own ground
FAIL saved again and loaded: its own ground
FAIL and stands on the old ground
```
The houses and the hero of the old save are right. The cause, read from the code: the check compares `landscape.voxel_field.digest()`, the whole ground, with the number written down for the old save; `game/world/grammar/valley_site_plan.gd` now cuts the 8 steps of the barrow's stair (`extra_pads`, z 136 to 140 at x -14) into every valley, an old journey's too. So the ground differs there at least. If that is meant, the old save's expected digest needs a new number and a reason; a check that the ground is the old one everywhere but in the stair would say more. This run does not show whether anything else in the ground moved.

```
[PASS] BM2 from the road to the foot of the stair (0.35 m short, 1.93 m below the sill) and out again (0.31 m short)
[PASS] BM3 rode there true, down true; up 0.10 m from the sill, looking out 1.00, the horse moved 0.00 m; beside her the key is 'mount', in the arch ''
[PASS] BM4 saved below twice true, loaded below true, up 0.10 m from the sill, the horse 0.00 m from where he left her
```
- BM2 has little room: 1.93 m where more than 1.85 is asked.
- What changed is the test (it saddles and rides the horse, walks 0.4 m further in, measures from another sill); the game's code for horse and stair is that of 073d6f85. A horse that was granted but never ridden still goes 92.94 m away over a save there; whether that matters is yours to say.
- test_barrow_end: BE1 with nothing off, BE6 with 4 ways into the water and out of each, BE7 6 things after the load.
- plant wall: BM2 red (4.09 m short), as it must be.
- **All 14 runs asked for are done: the 5 without a plant pass, the 9 plants are each caught.** test_home_land was run in addition.
- From 220425, on the base trial-s4b 950e90a4: test_live_play_fixes_b is red there too (ONBOARD 280 of 220 px; ARCH 162 mesh surfaces of 120, here 165).

## Every run on 924cbb6b (22:56 UTC, 15 of 15; a plant must be red)
| run | verdict | seconds | what is red |
|---|---|---|---|
| test_barrow_mouth | PASS | 332 |  |
| test_barrow_end | PASS | 246 |  |
| test_barrow_mouth, plant=wall | red, as it must be | 347 | [FAIL] BM2 from the road to the foot of the stair (4.09 m short, 0.18 m below the sill) and out again (0.32 m short) |
| test_barrow_mouth, plant=village | red, as it must be | 266 | [FAIL] BM3 rode there true, down true; up 120.64 m from the sill, looking out 1.00, the horse moved 0.00 m; beside her the key is 'mount', in the arch '' <br> [FAIL] BM4 saved below twice false, loaded below false, up 120.64 m from the sill, the horse 117.11 m from where he left her |
| test_barrow_mouth, plant=stray | red, as it must be | 345 | [FAIL] BM4 saved below twice true, loaded below true, up 0.10 m from the sill, the horse 117.11 m from where he left her |
| test_barrow_end, plant=aloft | red, as it must be | 220 | [FAIL] BE8 loaded below (true), he stands 40.00 m from floor that leads to the stair |
| test_barrow_end, plant=forget | red, as it must be | 210 | [FAIL] BE4 Fordkeeper 1 (story true), 3 things more, coin 120 to 210; a second go: 2 blades <br> [FAIL] BE5 after a load the chest is open (true) and there is 2 Fordkeeper |
| test_dungeon_puzzles_integrated | PASS | 4 |  |
| test_dungeon_puzzles_integrated, plant=haul | red, as it must be | 4 | [FAIL] The opened vault records the whole haul: 4 things of the catalogue, 901 pence by its prices :: pence=900, not in the catalogue at that price [], found ["saint_aldric_reliquary_chalice", "sunforged_ward_signet", "barony_chro |
| test_dungeon_puzzles_integrated, plant=machine | red, as it must be | 2 | [FAIL] All 47 captions of the five locks are in words :: ["Turns outer rune drum CW (+3): outer->MOON(x)."] |
| test_barrow_end, plant=afloat | red, as it must be | 159 | [FAIL] BE1 he lies on it, head to the left, hands on his breast (off: ["head at (-0.45, 1.31, 0.0)", "hips at (-0.03, 1.31, 0.0)", "foot_l at (0.76, 1.31, -0.12)", "foot_r at (0.76, 1.31, 0.12)", "hand_l at (-0.17, 1.49, -0.11)",  |
| test_barrow_end, plant=leak | red, as it must be | 161 | [FAIL] BE7 a chest of 6: one out, his own in, 6; after a load 5, nothing on the floor (0 heaps) |
| test_home_land | **RED** | 548 | FAIL the old save: its own ground <br> FAIL saved again and loaded: its own ground <br> FAIL and stands on the old ground |
| test_orientation_live | PASS | 239 |  |
| test_living_valley_integrated | PASS | 431 |  |

SCRIPT ERROR 0
