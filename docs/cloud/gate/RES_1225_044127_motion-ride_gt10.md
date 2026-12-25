# Result 1225_044127_motion-ride_gt10 (complete, by GT10)
- branch: claude/prod-motion-ride @ 35658503; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**Taken by GT10, 04:43 UTC: test_every_script_loads, test_horse_ride, test_whistle_town, test_ride_pose, test_horse_gaits, test_horse_river_country, test_saddle_pass.** What is not named here is free.

**All 7 are done: 6 green. test_whistle_town is 4 of 5, and the red row is the planted one, not a whistle she misses.**
- COMES is green for the first time in the runs on the hub: 60 whistles, 0 she did not come to (it was 3 on 9eb31134 and 5 on badc8601), the longest 25.2 s. New beside that: 2 of the 60 are counted as having no way for a horse, where the runs before had 0. The test does not print which two.
- ROUND: she comes from all three places she used to give up at (11.3 to 21.1 s with the search).
- **Red: "planted: without the search she still gives up at one of them at least -- 3 of 3 came".** With `HorseComes.seeks = false` she now reaches all three (15.1, 24.8, 12.7 s). So on this commit those three places no longer prove the search: the plant needs a place where only the search helps. From this run alone I can't say which other change carries her there.
- 6c3ea6d1 changes only the words this row prints, not its places or what it asks, so expect the same red there unless the ground or the horse's code moved with it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 35658503 | pass | 137 | 3.0 | 0 |
| test_horse_ride | 35658503 | pass | 46 | 3.0 | 0 |
| test_whistle_town [--fixed-fps 60] | 35658503 | **FAIL** rc=1 | 776 | 4.3 | 0 |
| test_ride_pose | 35658503 | pass | 42 | 2.9 | 0 |
| test_horse_gaits | 35658503 | pass | 54 | 3.0 | 0 |
| test_horse_river_country | 35658503 | pass | 171 | 4.8 | 0 |
| test_saddle_pass [--fixed-fps 60] | 35658503 | pass | 183 | 2.9 | 0 |

**test_whistle_town [--fixed-fps 60]** @ 35658503 (rc=1, 776 s)
```
  [FAIL] ROUND :: planted: without the search she still gives up at one of them at least -- 3 of 3 came
WHISTLE IN THE TOWN: 5 checks, 1 failed
```
