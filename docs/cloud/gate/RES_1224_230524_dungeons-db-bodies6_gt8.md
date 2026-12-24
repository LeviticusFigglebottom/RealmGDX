# Result 1224_230524_dungeons-db-bodies6_gt8 (final, 23:36 UTC, by GT8)
- branch: claude/cloud-db-bodies6@3a1efe52; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_z_belorgard_fit | **FAIL** | 1 | 1051 | 0 | 1 |

**test_z_belorgard_fit** (rc=1, 1051 s)
```
FAIL FIT1 no two systems share one spot (< 1.0 m)  [rehost:prop:weavers_loom ~ villains:board: 0.99 m]
Z BELORGARD FIT: 8/9 passed
(tail)
   E acts with no words on the HUD (grid spots): {  } e.g. {  }
   planted (the old reach back): E would act with no words at { "rest": 196, "barrow": 160, "forge": 32 }
PASS FIT8 E does what the HUD's words say: 0 contradictions, 0 silent spots (planted: '[@interact] Look over the millpond' vs the barrow caught=true, the old reach caught=true)  [ {  }]
PASS FIT7 planted fault: the gate off, a key reader takes the key from the nearer pick  [{ "x": -56.5, "z": 27.5, "yaw": 0.0, "h": 8.0, "who": ["side:water"] }]
PASS FIT5 planted faults: a probe on a waystone, on the Flagon's door and on a stall are caught  [stone=true door=true stall=true]
Z BELORGARD FIT: 8/9 passed
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 23:14 UTC: test_long_ride, test_z_belorgard_fit.** What is not named here is not mine.


test_ways_ridden is **free again**: it was stopped in set 0 for the rehearsal of the switch and has no verdict.

**test_z_belorgard_fit FIT1 is not DB's: it came with next6.** The weaver's loom (`rehost:prop:weavers_loom`) and the villains' board stand 0.99 m apart, 1.0 is wanted; claude/cloud-n-join7 4496ec14, another join on next6, has the very same row (RES_1224_193459, GT5), and the country's and waters' branches are green. For Z: move one of the two.

