# Result 1224_211245_worldgen_gt8 (final, 22:50 UTC, by GT8)
- branch: claude/prod-worldgen-country@5d4d5455; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_biome_flora | PASS | 0 | 456 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 211 | 0 | 0 |
| test_settlement_looks | PASS | 0 | 106 | 0 | 0 |
| test_settlement_placement | **FAIL** | 1 | 176 | 0 | 0 |

**test_biome_flora** (rc=0, 456 s)
```
```

**test_every_script_loads** (rc=0, 211 s)
```
```

**test_settlement_looks** (rc=0, 106 s)
```
SUMMARY 10/10
```

**test_settlement_placement** (rc=1, 176 s)
```
FAIL nothing loose, nothing askew: 8 faults { "prop": 8 }
SUMMARY 1 FAILED
(tail)
ok   a gate turned eleven degrees is caught
ok   a road that meets a wall and no gate is caught
ok   a gate with its sill a foot above the road is caught
ok   a gate with turf behind it is caught
ok   a stair across the way in is caught
ok   a missing run is caught
ok   a run a metre and a half too high is caught
SUMMARY 1 FAILED
```

**Taken by GT8, 21:22 UTC: test_every_script_loads, test_settlement_placement, test_settlement_looks, test_biome_flora.** Free: test_home_roads_ridden, test_ways_ridden_set_0.

**test_settlement_placement is newly red: "nothing loose, nothing askew", 8 props stand loose. It was green on 0ba9f26c, the commit asked for before (RES_1224_192352, GT3), so it came between 0ba9f26c and 5d4d5455.** The eight:
```
       seed 1 hamlet_2 hearthfolk capital: 229 buildings, 1 faults
         prop hamlet_2: crates at (-582.1, -257.6) stands loose, 3.6 m from settlement_hamlet_2_b29
       seed 1 hamlet_1 fenfolk city: 145 buildings, 1 faults
         prop hamlet_1: crates at (-67.0, -694.2) stands loose, 2.5 m from settlement_hamlet_1_b32
       seed 2 hamlet_2 fenfolk town: 94 buildings, 1 faults
         prop hamlet_2: crates at (-320.4, 538.9) stands loose, 3.1 m from settlement_hamlet_2_b51
       seed 2 hamlet_3 wellfolk town: 86 buildings, 1 faults
         prop hamlet_3: crates at (-620.2, -4.4) stands loose, 3.6 m from settlement_hamlet_3_b66
       seed 2 hamlet_1 forgefolk town: 99 buildings, 3 faults
         prop hamlet_1: crates at (-386.6, -414.8) stands loose, 3.2 m from settlement_hamlet_1_b61
         prop hamlet_1: barrels at (-353.5, -528.1) stands loose, 3.1 m from settlement_hamlet_1_b81
         prop hamlet_1: barrels at (-359.1, -527.1) stands loose, 2.1 m from settlement_hamlet_1_b82
       seed 2 hamlet_3 imperial town: 90 buildings, 1 faults
         prop hamlet_3: barrels at (-608.8, 31.9) stands loose, 4.1 m from settlement_hamlet_3_b3
```
- 5d4d54550d Plants keep off the road before a gate; no plot stays bare; a turned house keeps its true outline

