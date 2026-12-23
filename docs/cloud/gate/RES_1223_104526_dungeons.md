# Result 1223_104526_dungeons (part, 18 to come, 11:08 UTC, by GT8)
- branch: claude/prod-light@93747f90; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| carried_light | 0 | 107 | 0 | 1 |
| carried_light_plant_eternal | 1 | 100 | 0 | 1 |
| dungeon_watch | 0 | 295 | 0 | 1 |
| dungeon_watch_plant_still | 1 | 278 | 0 | 1 |
| light_here | 0 | 45 | 0 | 0 |
| test_barrow_end | 1 | 157 | 0 | 1 |
| test_barrow_halls | 0 | 510 | 0 | 0 |
| test_buon_fresco_integrated | 0 | 66 | 0 | 0 |
| test_ceramics_majolica_integrated | 0 | 24 | 0 | 0 |
| test_chandlers_perfumery_integrated | 0 | 26 | 0 | 0 |
| test_goldsmith_lapidary_integrated | 0 | 69 | 0 | 0 |
| test_royal_armoury_integrated | 0 | 31 | 0 | 0 |

**carried_light** (rc=0, 107 s)
```
SUMMARY test_carried_light: 7 passed, 0 failed
```

**carried_light_plant_eternal** (rc=1, 100 s)
```
  [FAIL] CL2 half way 100 of 100 left; the next is lit and on the key: false; then dark: 0.97; []
  [FAIL] CL4 a new candle: 100 of 100, the candle used false; then none: the lantern is his still and dark
  [FAIL] CL7 100 of 100 left, and as many in the save
SUMMARY test_carried_light: 4 passed, 3 failed
```

**dungeon_watch** (rc=0, 295 s)
```
SUMMARY test_dungeon_watch: 5 passed, 0 failed
```

**dungeon_watch_plant_still** (rc=1, 278 s)
```
  [FAIL] DW3 3 goblins: at noon 2 asleep, 1 on guard, 1 of them away from where the plan put them; by night 2 asleep; on floor they can walk: true
  [FAIL] DW4 after the bell 0 walked, 3 of 3 stand where this watch wants them
SUMMARY test_dungeon_watch: 3 passed, 2 failed
```

**light_here** (rc=0, 45 s)
```
SUMMARY test_light_here: 5 passed, 0 failed
```

**test_barrow_end** (rc=1, 157 s)
```
  [FAIL] BE2 chest, stone, between, way out, 34 m from it: ["[@interact] Open the chest", "[@interact] Read the stone", "", "[@interact] Climb back up", ""]
SUMMARY test_barrow_end: 9 passed, 1 failed
(tail)
  [PASS] BE8 loaded below (true), he stands 0.00 m from floor that leads to the stair
  [PASS] BE5 after a load the chest is open (true) and there is 1 Fordkeeper
  [PASS] BE7 a chest of 6: one out, his own in, 6; after a load 6, nothing on the floor (0 heaps)
  [PASS] BE6 4 ways into the water, 0 without a way out []
  [PASS] BE3 at the way out the key takes him up
SUMMARY test_barrow_end: 9 passed, 1 failed
WARNING: 244 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_barrow_halls** (rc=0, 510 s)
```
SUMMARY: 11/11 PASS, 0 FAIL
```

**test_buon_fresco_integrated** (rc=0, 66 s)
```
=== BUON FRESCO, ULTRAMARINE PIGMENTS & POLYPTYCHS SUMMARY: 30 passed, 0 failed (29569 ms) -> PASS ===
```

**test_ceramics_majolica_integrated** (rc=0, 24 s)
```
=== CERAMICS, MAJOLICA & ENCAUSTIC TILES GATE SUMMARY: 27 passed, 0 failed (18606 ms) -> PASS ===
```

**test_chandlers_perfumery_integrated** (rc=0, 26 s)
```
=== CHANDLERS, SOAPBOILERS & PERFUMERS GATE SUMMARY: 28 passed, 0 failed (19636 ms) -> PASS ===
```

**test_goldsmith_lapidary_integrated** (rc=0, 69 s)
```
=== GOLDSMITHS, LAPIDARIES & HALLMARKS SUMMARY: 30 passed, 0 failed (31129 ms) -> PASS ===
```

**test_royal_armoury_integrated** (rc=0, 31 s)
```
=== ROYAL ARMOURY GATE SUMMARY: 26 passed, 0 failed (26520 ms) -> PASS ===
```

`test_site_dungeon_play` in two processes with `--seeds 2` over all 25 kinds: at its default of 8 seeds it needs some two hours here.
op_lint (Python): **pass**, 0 open operators, 89 worker entries.


