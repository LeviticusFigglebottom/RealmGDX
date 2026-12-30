# Result 1230_133024_dungeons_gt11 (part, 3 to come, 13:55 UTC, by GT11)
- branch: claude/prod-dungeons-r29 @ 9f2ddb4d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **2 pass, 4 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 13:33 UTC: test_site_composer, test_db_bosses_unit, test_db_bosses_e2e, test_last_procession_live, preset_check of the two made_bearers_fire, and test_barrow_road seeds 13 and 14.** Seeds 11 and 12 are free.

**preset_check, both made_bearers_fire: 6 faults** (7cbf20d4 had 1, GT11b). New: on L1 the shortcut (mech:m_shortcut, link K02 at (445, 24, 94)) cannot be reached, in both. L1R03 has 94 places where a fight wants 96. All its lines:
```
== made_bearers_fire_1 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest 8e374b4f7ba5
  plan: ok
  built in 7928 ms, the end seen from 0 places in the first room
  walk: ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  shortcut: ok
  space: ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  view: ok
  play: ok
== made_bearers_fire_2 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest e8a28f4eae47
  plan: ok
  built in 7952 ms, the end seen from 0 places in the first room
  walk: ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  shortcut: ok
  space: ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  view: ok
  play: ok
PRESET CHECK faults=6
```

Still to come: test_barrow_road_seed13 (again, alone), test_barrow_road_seed14, test_db_bosses_e2e (again, alone)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_db_bosses_unit | 9f2ddb4d | pass | 59 | 3.3 | 0 | 0 | 0 |
| preset_check | 9f2ddb4d | **FAIL** rc=1 | 97 | 3.7 | 0 | 0 | 1 |
| test_site_composer | 9f2ddb4d | **FAIL** rc=1 | 262 | 3.8 | 0 | 0 | 2 |
| test_last_procession_live | 9f2ddb4d | pass | 396 | 5.1 | 0 | 13 | 2 |
| test_barrow_road_seed13 | 9f2ddb4d | **FAIL** rc=1 | 655 | 4.3 | 0 | 0 | 2 |
| test_site_composer (again, alone) | 9f2ddb4d | **FAIL** rc=1 | 213 | 3.7 | 0 | 0 | 0 |
| test_db_bosses_e2e | 9f2ddb4d | **FAIL** rc=1 | 188 | 4.9 | 0 | 1 | 0 |

**preset_check** @ 9f2ddb4d (rc=1, 97 s)
```
  walk: ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  shortcut: ok
  space: ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  view: ok
  play: ok
== made_bearers_fire_2 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest e8a28f4eae47
  plan: ok
  built in 7952 ms, the end seen from 0 places in the first room
  walk: ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  shortcut: ok
  space: ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  view: ok
  play: ok
PRESET CHECK faults=6

```

**test_site_composer** @ 9f2ddb4d (rc=1, 262 s)
```
  [FAIL] [CO2:made_bearers_fire_1] walk -- ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  [FAIL] [CO2:made_bearers_fire_1] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  [FAIL] [CO2:made_bearers_fire_2] walk -- ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  [FAIL] [CO2:made_bearers_fire_2] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
SUMMARY: 49/54 PASS, 5 FAIL
```

**test_barrow_road_seed13** @ 9f2ddb4d (rc=1, 655 s)
```
  [FAIL] BR4 novice, seed 13: comes before the lord (gave_up), falls ["L1R02", "L1R04", "L1R08", "L1R08", "L1R08"]
  [FAIL] BR4 novice, seed 13: seconds back to where he fell [93, 35, 58, 58, -1]
  [FAIL] BR2 careful: 5 falls in 1 journeys
  [FAIL] BR2 steady: 3 falls in 1 journeys
SUMMARY: 5/9 PASS, 4 FAIL
```

**test_site_composer (again, alone)** @ 9f2ddb4d (rc=1, 213 s)
```
  [FAIL] [CO2:made_bearers_fire_1] walk -- ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  [FAIL] [CO2:made_bearers_fire_1] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  [FAIL] [CO2:made_bearers_fire_2] walk -- ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  [FAIL] [CO2:made_bearers_fire_2] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
SUMMARY: 49/54 PASS, 5 FAIL
```

**test_db_bosses_e2e** @ 9f2ddb4d (rc=1, 188 s)
```
  [FAIL] BE5 what he kept is told on the screen: "Physician Maud Harrow the Black Physician falls. You take: blight ichor."
SUMMARY: 11/12 PASS, 1 FAIL
```
