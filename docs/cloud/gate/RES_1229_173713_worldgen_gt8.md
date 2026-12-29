# Result 1229_173713_worldgen_gt8 (final, 29 December 18:12 UTC, by GT8)
- branch: claude/prod-worldgen-r29@f0a1d85b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

Taken by GT8, 17:38 UTC: test_every_script_loads test_quarters test_parish test_settlement_doors test_settlement_planner. Free for others until a line here says otherwise: test_quarter_things test_hamlets_whole test_place_works test_region_plan.


test_settlement_planner: its one red row is the clock. 452 ms a settlement (gate 400) with two others beside; run again with one light one beside 238.9 ms and green; 86ae59887d, also with one beside, 217.8 ms. No verdict against the branch.
test_parish (red on d8ce9fd4 in PA2) and test_quarters (red there in seed 1 hamlet_6) are green now.

test_settlement_doors: the same red as on d8ce9fd4 (GT4: 30 of 39 doorways in seed 2; green on 86ae5988), so it is the branch, and f0a1d85b does not mend it:
```
ok   seed 2: the data moves the hours: night_from 23 opens 33 of 33 homes at 22:00 whose household is in
       settlement_hamlet_2_b1 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 137, "off": 1.18656539916992, "depth": -1.15983617305756, "at": (-544.4804, 27.75093, -491.1434) }; door (-544.9462, 28.9375, -492.4677) outside (-542.0562, 27.75, -490.342) inside (-545.792, 28.9375, -493.0898)
       settlement_hamlet_2_b13 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 134, "off": 1.18776893615723, "depth": -1.15960454940796, "at": (-544.2838, 29.99973, -508.6414) }; door (-543.7105, 31.1875, -507.3603) outside (-546.766, 30.0, -509.2403) inside (-542.8162, 31.1875, -506.8101)
       settlement_hamlet_2_b15 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 134, "off": 1.17993927001953, "depth": -1.1657567024231, "at": (-527.745, 29.00756, -522.6579) }; door (-526.4139, 30.1875, -522.1966) outside (-529.8785, 29.0, -521.2657) inside (-525.3999, 30.1875, -522.4691)
       settlement_hamlet_2_b16 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 134, "off": 1.17910766601562, "depth": -1.16003453731537, "at": (-538.559, 28.00839, -442.8656) }; door (-539.463, 29.1875, -443.9397) outside (-536.0082, 28.0, -442.9728) inside (-540.4741, 29.1875, -444.2227)
       settlement_hamlet_2_b20 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 137, "off": 1.1877498626709, "depth": -1.15947365760803, "at": (-563.7192, 30.74975, -467.6139) }; door (-564.9398, 31.9375, -468.3066) outside (-561.3645, 30.75, -468.602) inside (-565.9863, 31.9375, -468.2202)
       settlement_hamlet_2_b21 (settlement_hamlet_2, stilt_long): { "ok": false, "frames": 134, "off": 1.17977523803711, "depth": -1.1599805355072, "at": (-560.2781, 30.75772, -503.5068) }; door (-561.1029, 31.9375, -504.6428) outside (-557.7262, 30.75, -503.4312) inside (-562.0912, 31.9375, -504.9974)
FAIL seed 2: the player's body walks in through 30 of 39 doorways and stands on the floor inside, at least 0.90 m in (worst 0.01 m off the floor line, slowest 151 frames)
```

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| AGAIN_test_settlement_planner | PASS | 0 | 339 | 0 | 0 |
| BASE86AE_test_settlement_planner | PASS | 0 | 178 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 122 | 0 | 0 |
| test_parish | PASS | 0 | 182 | 0 | 0 |
| test_quarters | PASS | 0 | 206 | 0 | 0 |
| test_settlement_doors | **FAIL** | 1 | 240 | 0 | 0 |
| test_settlement_planner | **FAIL** | 1 | 391 | 0 | 0 |

**AGAIN_test_settlement_planner** (rc=0, 339 s)
```
SUMMARY 23/23
```

**BASE86AE_test_settlement_planner** (rc=0, 178 s)
```
SUMMARY 22/22
```

**test_every_script_loads** (rc=0, 122 s)
```
```

**test_parish** (rc=0, 182 s)
```
```

**test_quarters** (rc=0, 206 s)
```
```

**test_settlement_doors** (rc=1, 240 s)
```
FAIL seed 2: the player's body walks in through 30 of 39 doorways and stands on the floor inside, at least 0.90 m in (worst 0.01 m off the floor line, slowest 151 frames)
SETTLEMENT DOORS: 1 FAILED
SUMMARY 29/30
(tail)
ok   seed 2: at 03:00 all 46 are indoors
-- region off
ok   region off: no doors
ok   region off: no settlement crowd
SETTLEMENT DOORS: 1 FAILED
SUMMARY 29/30
```

**test_settlement_planner** (rc=1, 391 s)
```
FAIL the planner costs 452.3 ms a settlement at load (gate 400 ms)
SETTLEMENT PLANNER: 1 FAILED
SUMMARY 22/23
(tail)
ok   settlement.max_tier maps to the wealth cap
ok   buildings follow their hamlet's biome; world.climate frozen changes 3 hamlet biome(s) (["tundra", "taiga", "taiga"])
     design setup with settlements 2876 ms; planner at most 452.3 ms a settlement
FAIL the planner costs 452.3 ms a settlement at load (gate 400 ms)
SETTLEMENT PLANNER: 1 FAILED
SUMMARY 22/23
```
