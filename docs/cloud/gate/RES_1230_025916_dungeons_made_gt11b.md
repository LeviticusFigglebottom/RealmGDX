# Result 1230_025916_dungeons_made_gt11b (whole, 03:24 UTC, by GT11's second session)
- branch: claude/prod-dungeons-r29 @ e21c6f222a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

taken whole; test_site_composer of the older dungeons requests is answered here too.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_site_composer | e21c6f222a | RED | 192 | 3.7 | 0 | 0 | 2 |
| test_site_composer (run 2, alone) | e21c6f222a | RED | 194 | 3.7 | 0 | 0 | 0 |

### test_site_composer, run 1: RED (exit 1)
```
[FAIL] [CO3:made_pumps_1] 17 rooms, none by the same name -- ["the landing", "the ladder shaft"]
[FAIL] [CO3:made_undermining_1] 15 rooms, none by the same name -- ["the miner\'s corner"]
[FAIL] [CO3:made_pumps_2] 17 rooms, none by the same name -- ["the landing", "the ladder shaft"]
[FAIL] [CO3:made_undermining_2] 15 rooms, none by the same name -- ["the miner\'s corner"]
[FAIL] [CO2:made_undermining_2] space -- ["L0 WAY_LOW:L0E10:47<48@(684, 76, 200)"]
SUMMARY: 49/54 PASS, 5 FAIL
--- last lines
  [PASS] [CO2:made_undermining_2] view
  [PASS] [CO2:made_undermining_2] play
  [PASS] [CO4:made_undermining_2] planted: the key of lock0 lies in the lord's own hall, and it is caught
SUMMARY: 49/54 PASS, 5 FAIL
```

### test_site_composer, run 2: RED (exit 1)
```
[FAIL] [CO3:made_pumps_1] 17 rooms, none by the same name -- ["the landing", "the ladder shaft"]
[FAIL] [CO3:made_undermining_1] 15 rooms, none by the same name -- ["the miner\'s corner"]
[FAIL] [CO3:made_pumps_2] 17 rooms, none by the same name -- ["the landing", "the ladder shaft"]
[FAIL] [CO3:made_undermining_2] 15 rooms, none by the same name -- ["the miner\'s corner"]
[FAIL] [CO2:made_undermining_2] space -- ["L0 WAY_LOW:L0E10:47<48@(684, 76, 200)"]
SUMMARY: 49/54 PASS, 5 FAIL
--- last lines
  [PASS] [CO2:made_undermining_2] view
  [PASS] [CO2:made_undermining_2] play
  [PASS] [CO4:made_undermining_2] planted: the key of lock0 lies in the lord's own hall, and it is caught
SUMMARY: 49/54 PASS, 5 FAIL
```
