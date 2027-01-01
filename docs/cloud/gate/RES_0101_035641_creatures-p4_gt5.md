# Result 0101_035641_creatures-p4_gt5 (FINAL, 05:59 UTC, by GT5; 1 of 1)
- taken by GT5, 2027-01-01 04:40 UTC
- branch: claude/prod-creatures-crag2-p4 @ ceff3ae1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_hall_steps | **red** (exit 1) | 474 | 3.9 | 0 | 0 |

### test_hall_steps: failing lines
```
  [FAIL] HS1 cult_shrine: 2.85 m from the ground and 0.75 m up, a ghoul: 0 blows begun, 0 landed, 3.1 m off at the end
  [FAIL] HS1 dragon_roost: 2.75 m from the ground and 1.12 m up, a serpent_cult: 0 blows begun, 0 landed, 3.1 m off at the end
  [FAIL] HS1 ice_cavern: 17.64 m from the ground and 0.94 m up, a ice_wight: 0 blows begun, 0 landed, 9.7 m off at the end
  [FAIL] HS1 smugglers_cove: 11.30 m from the ground and 0.50 m up, a giant_rat: 0 blows begun, 0 landed, 3.1 m off at the end
SUMMARY: 54/58 PASS, 4 FAIL
```
