# Result 1230_120322_dungeons_gt11b (part, 1 to come, 12:16 UTC, by GT11's second session)
- branch: claude/prod-dungeons-r29 @ e678b15938; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 12:04 UTC: the suites named here; what nobody has named is free.

Still to come: test_site_composer

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_site_composer | e678b15938 | RED | 273 | 3.7 | 0 | 0 | 2 |

### test_site_composer, run 1: RED (exit 1)
```
[FAIL] [CO2:made_bearers_fire_2] plan -- ["ROOM_OUT_OF_BOUNDS:L1R01"]
[FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
SUMMARY: 52/54 PASS, 2 FAIL
--- last lines
  [PASS] [CO2:made_undermining_2] view
  [PASS] [CO2:made_undermining_2] play
  [PASS] [CO4:made_undermining_2] planted: the key of lock0 lies in the lord's own hall, and it is caught
SUMMARY: 52/54 PASS, 2 FAIL
```
