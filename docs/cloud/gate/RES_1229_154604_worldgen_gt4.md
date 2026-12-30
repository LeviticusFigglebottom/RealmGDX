# Result 1229_154604_worldgen_gt4 (final)
- branch: claude/prod-worldgen-r29; run on 86ae5988, d8ce9fd4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 6 pass, 4 not green; SCRIPT ERROR 15

**test_quarters, one row red:** seed 1 hamlet_6 (pens, round): the first thing of its row, great_pens, found no place in the middle, so the audit reads the second, a water_trough (`first` is false, quarter.gd:1221 and :1243). All other hamlets of seeds 1, 3 and 4 have no fault, the pens of seed 3 hamlet_3 and seed 4 hamlet_5 too. The suite is new on this branch, so 86ae59887d has nothing to compare. Why the pens did not fit there I have not looked for.

**test_parish, two causes:**
1. **SCRIPT ERROR, 15 times, the game's: `open` is read before it is set.** Quarter.lay calls side_lane at quarter.gd:361 for a village's core of more than 14; side_lane asks is_open (:389), which reads `place["open"]` (:532). For a place that no form gave an "open" the default is only laid at :373-374, after the call. All 15 lines come this way. Cure by reading, not tried: move those two lines above the side lane's block. It came with 69b1544f01.
2. **PA2, five rows: hamlets of a village bear the village's bare name:** seed 1 Draunbrook (three places of one name, one hamlet beside is rightly "Draunbrook Landing") and Ithenholt; seed 3 Rosenfell, Draagard. Where the suffix is lost I have not looked for.

**test_settlement_doors, one row red:** seed 2, 30 of 39 doorways walked in. The six printed are all `stilt_long` of hamlet_2: the body stays at the ground, 1.19 m under the floor and 1.16 m before the door, so it does not climb the house's steps. **The suite is green on 86ae59887d (39 of 39), but the fault is NOT new (corrected 18:23 UTC):** test_house_entries on 86ae59887d cannot get into stilt_house or stilt_long either, with the same 1.16 m before the door (RES_1229_181311_worldgen_gt4). The forms are at fault on both; on this branch the seeds of the suite now hold such houses.

**test_settlement_planner, one row red, a time:** 595.7 ms a settlement, gate 400 ms, measured beside other suites and an import, so a number and no verdict. The lane has moved on to f0a1d85be, so this sha is not measured again; 86ae59887d is measured alone on the box (row below), as the number to compare with. On 25 December this lane's rows were at 558 and 536 ms (RES_1225_104637_worldgen_gt5).


Closed: the planner's time alone on 86ae59887d was not measured; the lane has moved on by many commits.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 244 | 3.1 | 0 | - | d8ce9fd4 |
| test_quarters | - | RED (exit 1) | 380 | 3.3 | 0 | - | d8ce9fd4 |
| test_parish | - | RED (exit 1) | 373 | 3.1 | 15 | - | d8ce9fd4 |
| test_hamlets_whole | - | PASS | 179 | 3.2 | 0 | - | d8ce9fd4 |
| test_settlement_doors | --fixed-fps 60 | RED (exit 1) | 401 | 6.4 | 0 | - | d8ce9fd4 |
| test_place_works | - | PASS | 235 | 3.2 | 0 | - | d8ce9fd4 |
| test_quarter_things | - | PASS | 134 | 3.1 | 0 | - | d8ce9fd4 |
| test_common_rules | - | PASS | 71 | 3.1 | 0 | - | d8ce9fd4 |
| test_settlement_planner | - | RED (exit 1) | 591 | 3.2 | 0 | - | d8ce9fd4 |
| test_settlement_doors on 86ae5988 | --fixed-fps 60 | PASS | 438 | 5.8 | 0 | - | 86ae5988 |

test_quarters, the failing lines:
```
FAIL seed 1 hamlet_6: no fault ["hamlet_6 quarter q0 pens: its middle is a water_trough, not its great_pens"]
```

test_parish, the failing lines:
```
FAIL PA2 seed 1: 'Draunbrook' is the name of one place
FAIL PA2 seed 1: 'Draunbrook' is the name of one place
FAIL PA2 seed 1: 'Ithenholt' is the name of one place
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
FAIL PA2 seed 3: 'Rosenfell' is the name of one place
FAIL PA2 seed 3: 'Draagard' is the name of one place
```

test_settlement_doors, the failing lines:
```
FAIL seed 2: the player's body walks in through 30 of 39 doorways and stands on the floor inside, at least 0.90 m in (worst 0.01 m off the floor line, slowest 151 frames)
SUMMARY 29/30
```

test_settlement_planner, the failing lines:
```
FAIL the planner costs 595.7 ms a settlement at load (gate 400 ms)
SUMMARY 22/23
```
