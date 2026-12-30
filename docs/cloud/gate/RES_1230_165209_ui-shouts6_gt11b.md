# Result 1230_165209_ui-shouts6_gt11b (whole, 18:38 UTC, by GT11's second session)
- branch: claude/prod-ui-shouts @ f6fdd9e78a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 16:52 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_killing_in_the_hall | f6fdd9e78a | RED | 606 | 4.8 | 0 | 0 | 1 |
| test_killing_in_the_hall (run 2, beside 1) | f6fdd9e78a | killed (memory?) | 93 | 4.2 | 0 | 0 | 1 |

### test_killing_in_the_hall, run 1: RED (exit 1)
```
FAIL KH9 PLANTED: the dead call: orin_forge  [[true, false, [[72057594037927938, "Orin: Help! Fetch the watch!"]], [], false, []]]
--- last lines
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS KH7 a save loaded, nothing of the undone evening is still said  [[]]
KILLING IN THE HALL: 1 failed
```

### test_killing_in_the_hall, run 2: killed (memory?) (exit -9)
```
(no FAIL line)
--- last lines

region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 25 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
```
