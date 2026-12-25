# Result 1225_034815_motion-ride_gt10 (part, 2 to come, by GT10)
- branch: claude/prod-motion-ride @ 9eb31134; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 03:49 UTC: test_whistle_town, test_we_horse_keys, test_horse_river_country.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_whistle_town [--fixed-fps 60] | 9eb31134 | **FAIL** rc=1 | 638 | 3.9 | 0 |

**test_whistle_town [--fixed-fps 60]** @ 9eb31134 (rc=1, 638 s)
```
  [FAIL] COMES :: every whistle with a way brings her -- 60 whistles, 0 without any way for a horse, 3 she did not come to, the longest of the others 32.3 s
WHISTLE IN THE TOWN: 3 checks, 1 failed
```
