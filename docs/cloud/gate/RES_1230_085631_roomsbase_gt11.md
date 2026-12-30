# Result 1230_085631_roomsbase_gt11 (final, 09:21 UTC, by GT11)
- branch: claude/prod-ui-pages @ 7d50c6d8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 2 not**; SCRIPT ERROR lines, all runs: 0

taken by GT11, 08:59 UTC: both suites.

**Both are red here, in one row each (S6 of m5, M6 of m7: "Chronicle SiteDescriptor"). Both suites are red on 86ae59887 too** (RES_1230_idle_z-r29-full_gt11b.md; that file gives no row there), and on 939a4895 and d139848c. The tests expect culture "hearthfolk" for every number from 0 to 10. A repeat of each follows.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_m5_structures_integrated [--fixed-fps 60] | 7d50c6d8 | **FAIL** rc=1 | 217 | 3.2 | 0 | 1 | 1 |
| test_m7_structures_integrated [--fixed-fps 60] | 7d50c6d8 | **FAIL** rc=1 | 266 | 3.2 | 0 | 1 | 2 |
| test_m5_structures_integrated [--fixed-fps 60] (again) | 7d50c6d8 | **FAIL** rc=1 | 207 | 3.2 | 0 | 1 | 1 |
| test_m7_structures_integrated [--fixed-fps 60] (again) | 7d50c6d8 | **FAIL** rc=1 | 255 | 3.2 | 0 | 1 | 2 |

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

**test_m5_structures_integrated [--fixed-fps 60] (again)** @ 7d50c6d8 (rc=1, 207 s)
```
  [FAIL] S6: Chronicle SiteDescriptor (int culture 0..10, culture_map, plan_seed, gore_level) — culture=hearthfolk mapped=fjordfolk seed=987654 gore=full
=== M5 STRUCTURES INTEGRATED SUMMARY: 120 passed, 1 failed (173011 ms) -> FAIL ===
```

**test_m7_structures_integrated [--fixed-fps 60] (again)** @ 7d50c6d8 (rc=1, 255 s)
```
  [FAIL] M6: Chronicle SiteDescriptor (int culture 0..10, culture_map, plan_seed, gore_level) — culture=hearthfolk mapped=fjordfolk seeds=987654/123456
=== M7 STRUCTURES INTEGRATED SUMMARY: 115 passed, 1 failed (220631 ms) -> FAIL ===
```
