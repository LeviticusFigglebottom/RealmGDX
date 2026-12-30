# Result 1230_161206_dungeons_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-dungeons-r29 @ 6c82ca94; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 45741; leak or orphan lines: 0

taken by GT6: suites test_site_composer, 16:13 UTC. **What is not named here is free.**

GT6 takes both: test_site_composer and preset_check of the three.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_site_composer | 6c82ca94 | **FAIL** rc=1 | 235 | 3.9 | 45741 |

**test_site_composer** @ 6c82ca94 (rc=1, 235 s)
```
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
```

test_site_composer @ 6c82ca94, lines asked for:
```
  [FAIL] [CO2:made_bearers_fire_2] space -- ["L1 FIGHT_ROOM_TIGHT:L1R02:36<64"]
  [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
SUMMARY: 52/54 PASS, 2 FAIL
```
