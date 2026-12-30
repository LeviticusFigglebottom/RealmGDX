# Result 1230_085631_roomsbase_gt11 (part, 2 to come, 09:05 UTC, by GT11)
- branch: claude/prod-ui-pages @ 7d50c6d8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 2 not**; SCRIPT ERROR lines, all runs: 0

taken by GT11, 08:59 UTC: both suites.

Still to come: test_m5_structures_integrated (again, alone), test_m7_structures_integrated (again, alone)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_m5_structures_integrated [--fixed-fps 60] | 7d50c6d8 | **FAIL** rc=1 | 217 | 3.2 | 0 | 1 | 1 |
| test_m7_structures_integrated [--fixed-fps 60] | 7d50c6d8 | **FAIL** rc=1 | 266 | 3.2 | 0 | 1 | 2 |

**test_m5_structures_integrated [--fixed-fps 60]** @ 7d50c6d8 (rc=1, 217 s)
```
  [FAIL] S6: Chronicle SiteDescriptor (int culture 0..10, culture_map, plan_seed, gore_level) — culture=hearthfolk mapped=fjordfolk seed=987654 gore=full
=== M5 STRUCTURES INTEGRATED SUMMARY: 120 passed, 1 failed (181145 ms) -> FAIL ===
```

**test_m7_structures_integrated [--fixed-fps 60]** @ 7d50c6d8 (rc=1, 266 s)
```
  [FAIL] M6: Chronicle SiteDescriptor (int culture 0..10, culture_map, plan_seed, gore_level) — culture=hearthfolk mapped=fjordfolk seeds=987654/123456
=== M7 STRUCTURES INTEGRATED SUMMARY: 115 passed, 1 failed (229242 ms) -> FAIL ===
```
