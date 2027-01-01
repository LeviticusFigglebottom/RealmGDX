# Result 0101_112526_worldgen-y1-p4_gt8 (FINAL, 11:38 UTC, by GT8)
- branch: claude/prod-worldgen-five-try44-p4@c01c11fd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 146 | 0 | 0 |
| zz_plan_dump | PASS | 0 | 306 | 0 | 0 |

**test_every_script_loads** (rc=0, 146 s)
```
```

**zz_plan_dump** (rc=0, 306 s)
```
```

**Taken by GT8, 11:27 UTC: test_every_script_loads, zz_plan_dump.** What is not named here is free.

**zz_plan_dump on c01c11fd (dark_age:3:5 and shattered_provinces:4:5, PD_BIG=1): rc 0, 306 s, no SCRIPT ERROR.** The lines asked for, whole:
```
  T road run (65.41452, -1651.35)
  T road run (59.05529, -1647.456)
  T road corner (61.81128, -1650.355)
  A wall hamlet_4: a gap of 14.9 m at (69, -1652)
  A wall hamlet_4: a gap of 14.9 m at (56, -1645)
DUMP dark_age:3:5 settlement_hamlet_4 Zanodor city of clanfolk, 197 houses, 15 quarters, ruled by realm, river 110 m, water 999 m, walls 147, wealth 3
DUMP dark_age:3:5 settlement_hamlet_5 Yrestead town of clanfolk, 67 houses, 5 quarters, ruled by -, river 128 m, water 999 m, walls 88, wealth 3
  T road run (-312.0652, -2624.758)
  T road run (-315.4472, -2616.812)
  T road corner (-312.4244, -2619.431)
DUMP shattered_provinces:4:5 settlement_hamlet_4 Bramarmund town of fjordfolk, 60 houses, 6 quarters, ruled by -, river 182 m, water 786 m, walls 90, wealth 3
  A wall hamlet_5: a gap of 15.5 m at (-312, -2630)
  A wall hamlet_5: a gap of 15.4 m at (-318, -2614)
DUMP shattered_provinces:4:5 settlement_hamlet_5 Ashebrook city of fjordfolk, 163 houses, 13 quarters, ruled by realm, river 104 m, water 999 m, walls 134, wealth 3
```
test_every_script_loads on the same sha: green (146 s).

