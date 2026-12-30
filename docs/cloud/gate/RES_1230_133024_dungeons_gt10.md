# Result 1230_133024_dungeons_gt10 (part, 3 to come, by GT10)
- branch: claude/prod-dungeons-r29 @ 9f2ddb4d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 1 red at the first run, 3 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 13:35 UTC: test_barrow_road seeds 11 and 12** (steady, careful, novice), each its own job. The four suites, the preset check and seeds 13 and 14 are GT11's; a suite that had begun here is finished and stands below.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_site_composer | 9f2ddb4d | **FAIL** rc=1 | 206 | 3.9 | 0 |

**test_site_composer** @ 9f2ddb4d (rc=1, 206 s)
```
  [FAIL] [CO2:made_bearers_fire_1] walk -- ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  [FAIL] [CO2:made_bearers_fire_1] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  [FAIL] [CO2:made_bearers_fire_2] walk -- ["L1 UNREACHABLE_LINK:K02@(445, 24, 94)", "L1 UNREACHABLE_POINT:mech:m_shortcut@(445, 24, 94)"]
  [FAIL] [CO2:made_bearers_fire_2] space -- ["L1 FIGHT_ROOM_TIGHT:L1R03:94<96"]
  [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
SUMMARY: 49/54 PASS, 5 FAIL
```
