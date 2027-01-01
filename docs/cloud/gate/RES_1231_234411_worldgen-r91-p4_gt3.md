# Result 1231_234411_worldgen-r91-p4_gt3 (part, 1 to come, 00:20 UTC, by GT3)
- branch: claude/prod-worldgen-five-try32-p4 @ e7e478d92; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_towns_whole_only_old_empire_1_old_empire_2_old_empire_3_old_empire_4.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**All of r91 is GT3's: test_every_script_loads, test_towns_whole dark_age, free_cities, old_empire.** r92 and r93 are free.
dark_age 1 to 4:
- `FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-753.3, -1564.0) is straight (4.4 m aside at most, 100 m long)]`
- `test_towns_whole: FAIL (1)`

**The cure this commit is for does not reach Elorthas:** the row reads to the decimetre as in whole5, whole6, whole7 and whole8 (gate (-753.3, -1564.0), 4.4 m aside, 100 m long).

free_cities 1 to 4:
- `test_towns_whole: PASS`


2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 142 | 3.0 | 2 |
| test_towns_whole_only_dark_age_1_dark_age_2_dark_age_3_dark_age_4 | **red** | 403 | 3.3 | 2 |
| test_towns_whole_only_free_cities_1_free_cities_2_free_cities_3_free_cities_4 | PASS | 408 | 3.3 | 2 |

test_towns_whole_only_dark_age_1_dark_age_2_dark_age_3_dark_age_4:
```
FAIL TW5 nobody looks out of the town from the market: 1 faults  [dark_age:2 Elorthas: the way to the gate at (-753.3, -1564.0) is straight (4.4 m aside at most, 100 m long)]
test_towns_whole: FAIL (1)
```
