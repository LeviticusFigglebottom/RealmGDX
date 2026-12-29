# Result 1229_181704_weapons_gt6 (complete, by GT6)
- branch: claude/prod-weapons-r29 @ e642390a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **11 pass, 8 red, 0 to come**; SCRIPT ERROR lines: 8; leak or orphan lines: 7

taken by GT6: suites test_ws8b_valley_barrow, test_ws8b_ranged_spells, test_db_archer, test_delve_settings, test_db_posts_e2e, test_bow_draw_pose, test_relaxed_no_cost, test_combat_sys, test_swing_contact, test_rig, test_throwing, test_every_script_loads, test_playtest3_wave1, test_playtest3_wave2, 18:18 UTC. **What is not named here is free.**

- **test_combat_sys**: the same row (telegraphs of outlaw_caster) is red on 86ae5988 and fed5ee5c; not from this branch.
- **test_rig**: the stairs, red on 86ae5988 as well (RES_1229_153850_ui-r29a_gt6).
- **test_ws8b_valley_barrow** L3 ("Continue: the barrow then runs on ... sim_time 0.000") is red in the same words on 86ae5988 and on fed5ee5c; not from this branch.

GT6 takes besides, 19:04 UTC: test_throwing; test_playtest3_wave1; test_playtest3_wave2; .

- **test_throwing** on e642390a: the straw men again (`target["state"]`, valley_combat_encounters.gd:1425), mended in 0e608064. That suite and the two waves run on 0e608064.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_ws8b_valley_barrow | e642390a | **FAIL** rc=1 | 141 | 4.8 | 0 |
| test_ws8b_ranged_spells | e642390a | pass | 68 | 3.9 | 0 |
| test_db_archer | e642390a | pass | 88 | 3.8 | 0 |
| test_delve_settings | e642390a | pass | 42 | 3.2 | 0 |
| test_db_posts_e2e | e642390a | pass | 265 | 5.2 | 0 |
| test_bow_draw_pose | e642390a | pass | 50 | 3.3 | 0 |
| test_relaxed_no_cost | e642390a | pass | 56 | 3.3 | 0 |
| test_combat_sys | e642390a | **FAIL** rc=1 | 50 | 3.3 | 0 |
| test_swing_contact [--fixed-fps 60] | e642390a | pass | 72 | 3.4 | 0 |
| test_rig [--fixed-fps 60] | e642390a | **FAIL** rc=1 | 78 | 3.4 | 0 |
| test_throwing [--fixed-fps 60] | e642390a | **FAIL** rc=1 | 179 | 4.5 | 8 |
| test_every_script_loads | e642390a | pass | 150 | 3.4 | 0 |
| test_combat_sys (old_build) | 86ae5988 | **FAIL** rc=1 | 48 | 3.3 | 0 |
| test_combat_sys (fed5) | fed5ee5c | **FAIL** rc=1 | 44 | 3.3 | 0 |
| test_ws8b_valley_barrow (old_build) | 86ae5988 | **FAIL** rc=1 | 124 | 4.6 | 0 |
| test_ws8b_valley_barrow (fed5) | fed5ee5c | **FAIL** rc=1 | 120 | 4.6 | 0 |
| test_throwing [--fixed-fps 60] | 0e608064 | pass | 167 | 4.6 | 0 |
| test_playtest3_wave1 | 0e608064 | pass | 86 | 5.0 | 0 |
| test_playtest3_wave2 | 0e608064 | pass | 72 | 4.9 | 0 |

**test_ws8b_valley_barrow** @ e642390a (rc=1, 141 s)
```
  [FAIL] [L3] Continue: the barrow then runs on, the slot's record unchanged -- sim_time 0.000
SUMMARY: 8/9 PASS, 1 FAIL (97588 ms)
```

**test_combat_sys** @ e642390a (rc=1, 50 s)
```
    x valley telegraphs = combat_enemies.json x 60 (17 rows) ["outlaw_caster.cast", "outlaw_caster.strike"]
COMBAT SYS: 123 checks, 1 failed
```

**test_rig [--fixed-fps 60]** @ e642390a (rc=1, 78 s)
```
    x walked up six 4-voxel stairs (y 0.509, want 1.500)
FAIL stairs
  FAILED stairs: walked up six 4-voxel stairs (y 0.509, want 1.500)
RIG TESTS: 174 checks, 1 failed, 26.6 s
```

**test_throwing [--fixed-fps 60]** @ e642390a (rc=1, 179 s)
```
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
CHECK FAIL FLY it strikes the straw man it was aimed at []
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
CHECK FAIL HARD a held throw hurts more than a flick 0.0 against 0.0
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
CHECK FAIL FLY wpn.thrown.axe strikes and comes to rest [0, "throwing_axe", {  }]
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
CHECK FAIL FLY wpn.thrown.knife strikes and comes to rest [0, "throwing_knife", {  }]
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
CHECK FAIL FLY wpn.thrown.rock strikes and comes to rest [0, "sling_stone", {  }]
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
TEST throwing FAIL (35 checks, 5 failed)
```

**test_combat_sys (old_build)** @ 86ae5988 (rc=1, 48 s)
```
    x valley telegraphs = combat_enemies.json x 60 (17 rows) ["outlaw_caster.cast", "outlaw_caster.strike"]
COMBAT SYS: 123 checks, 1 failed
```

**test_combat_sys (fed5)** @ fed5ee5c (rc=1, 44 s)
```
    x valley telegraphs = combat_enemies.json x 60 (17 rows) ["outlaw_caster.cast", "outlaw_caster.strike"]
COMBAT SYS: 123 checks, 1 failed
```

**test_ws8b_valley_barrow (old_build)** @ 86ae5988 (rc=1, 124 s)
```
  [FAIL] [L3] Continue: the barrow then runs on, the slot's record unchanged -- sim_time 0.000
SUMMARY: 8/9 PASS, 1 FAIL (80851 ms)
```

**test_ws8b_valley_barrow (fed5)** @ fed5ee5c (rc=1, 120 s)
```
  [FAIL] [L3] Continue: the barrow then runs on, the slot's record unchanged -- sim_time 0.000
SUMMARY: 8/9 PASS, 1 FAIL (79747 ms)
```
