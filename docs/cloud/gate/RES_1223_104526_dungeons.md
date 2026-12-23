# Result 1223_104526_dungeons (final, 11:33 UTC, by GT8)
- branch: claude/prod-light@93747f90; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| BASE_test_barrow_end | 0 | 286 | 0 | 1 |
| BASE_test_crafting_integrated | 1 | 2 | 0 | 0 |
| again_test_barrow_end | 1 | 153 | 0 | 1 |
| carried_light | 0 | 107 | 0 | 1 |
| carried_light_plant_eternal | 1 | 100 | 0 | 1 |
| data_tools | 1 | 1190 | 0 | 0 |
| dungeon_watch | 0 | 295 | 0 | 1 |
| dungeon_watch_plant_still | 1 | 278 | 0 | 1 |
| light_here | 0 | 45 | 0 | 0 |
| play_2seeds_a | 0 | 565 | 0 | 0 |
| play_2seeds_b | 0 | 452 | 0 | 0 |
| test_barrow_end | 1 | 157 | 0 | 1 |
| test_barrow_halls | 0 | 510 | 0 | 0 |
| test_buon_fresco_integrated | 0 | 66 | 0 | 0 |
| test_ceramics_majolica_integrated | 0 | 24 | 0 | 0 |
| test_chandlers_perfumery_integrated | 0 | 26 | 0 | 0 |
| test_craft_guilds_integrated | 0 | 23 | 0 | 0 |
| test_crafting_integrated | 1 | 2 | 0 | 0 |
| test_goldsmith_lapidary_integrated | 0 | 69 | 0 | 0 |
| test_horology_bells_integrated | 0 | 70 | 0 | 0 |
| test_item_loop | 0 | 39 | 0 | 0 |
| test_items_valley_live | 0 | 145 | 0 | 1 |
| test_luthiers_pipe_organs_integrated | 0 | 70 | 0 | 0 |
| test_optics_integrated | 0 | 70 | 0 | 0 |
| test_papermill_vellum_integrated | 0 | 63 | 0 | 0 |
| test_review_loot_provenance_text | 0 | 0 | 0 | 0 |
| test_royal_armoury_integrated | 0 | 31 | 0 | 0 |
| test_sculptor_foundry_integrated | 0 | 34 | 0 | 0 |
| test_start_gear | 0 | 64 | 0 | 0 |
| test_tannery_saddlery_integrated | 0 | 61 | 0 | 0 |
| test_wheelwright_integrated | 0 | 55 | 0 | 0 |

**BASE_test_barrow_end** (rc=0, 286 s)
```
SUMMARY test_barrow_end: 10 passed, 0 failed
```

**BASE_test_crafting_integrated** (rc=1, 2 s)
```
  [FAIL] [C1] examples.json derivation parity: 7/7 worked examples match across heat, precision, 15 axes, essences, stats & quirks (Example C: bog iron alone, peat hearth, water quench, no temper (what a poor fen village makes): stats.light_damage 11.3 != 9.3; Example F: obsidian knife (knapped; no fire, no quench): stats.light_damage 14.4 != 11.8; Example G: bronze spearhead from copper + tin (1/8), wood fire with bellows, water quench (barely matters): stats.light_damage 25.9 != 22.5)
INTEGRATED CRAFTING GATES: FAIL (42/43 passed, 622 ms)
(tail)
  [PASS] [C7] LootRoller edge cases & NaN/Inf fallback hashes deterministic & distinct
-- Gate C8: Per-Slot (slot, seq) ID Minting, CommandOps & Format-3 SaveGame LDGR Round-Trip --
  [PASS] [C8] Per-slot (slot, seq) item ID minting: 10/10 unique >2^53 $i64 IDs, exact (slot, seq) decoding & Slot 1 100%% independent of Slot 0 mints
  [PASS] [C8] CommandOps & GameCommand dispatch (&'craft' + &'give_item' + registered crafting ops) verified
  [PASS] [C8] Format-3 SaveGame LDGR direct write/validate/read round-trip bit-identical (slot0=6aeb128d1f5cb006, slot1=a5958093c9826536)
  [PASS] [C8] GameSession Format-3 .rlmsav LDGR subsystem round-trip bit-identical across both slots
CRAFTING_DIGEST=73461b7daa5928e4a5d65c84298a8b14f7dc15e3f7be0e6d68ac988d54c26cb3
INTEGRATED CRAFTING GATES: FAIL (42/43 passed, 622 ms)
```

**again_test_barrow_end** (rc=1, 153 s)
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

**data_tools** (rc=1, 1190 s)
```
15 passed in 1.51s
28 passed in 0.74s
321 passed in 2.84s
39 passed in 0.47s
19 passed in 0.38s
25 passed in 0.20s
21 passed in 0.23s
3 passed in 0.06s
48 passed, 1 skipped in 9.82s
17 passed in 0.22s
23 passed, 1 skipped in 5.61s
50 passed in 28.59s
18 passed in 0.15s
19 passed in 0.28s
20 passed in 0.36s
10 passed in 0.05s
30 passed in 113.00s (0:01:53)
11 passed in 1.09s
19 passed in 0.08s
5 passed in 0.04s
14 passed in 0.30s
18 passed in 114.81s (0:01:54)
22 passed in 0.55s
27 passed in 12.13s
15 passed in 0.21s
14 passed in 0.45s
14 passed in 0.53s
12 passed in 8.23s
407 passed in 49.67s
11 passed in 0.10s
14 passed in 18.49s
11 passed in 0.11s
24 passed in 15.09s
78 passed in 22.77s
54 passed in 5.90s
31 passed in 6.84s
16 passed in 3.07s
128 passed in 1.64s
1 failed, 175 passed in 205.80s (0:03:25)
-- FAIL: mod_lint tests (206 s)
8 passed in 0.14s
3 passed in 0.03s
11 passed in 2.56s
5 passed in 0.73s
== summary (98/99 passed, 1190 s, reports in /tmp/data_tools_ci.5oyIu5)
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

**play_2seeds_a** (rc=0, 565 s)
```
SUMMARY: 16/16 PASS, 0 FAIL
```

**play_2seeds_b** (rc=0, 452 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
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

**test_craft_guilds_integrated** (rc=0, 23 s)
```
=== CRAFT GUILDS GATE SUMMARY: 23 passed, 0 failed (21370 ms) -> PASS ===
```

**test_crafting_integrated** (rc=1, 2 s)
```
  [FAIL] [C1] examples.json derivation parity: 7/7 worked examples match across heat, precision, 15 axes, essences, stats & quirks (Example C: bog iron alone, peat hearth, water quench, no temper (what a poor fen village makes): stats.light_damage 11.3 != 9.3; Example F: obsidian knife (knapped; no fire, no quench): stats.light_damage 14.4 != 11.8; Example G: bronze spearhead from copper + tin (1/8), wood fire with bellows, water quench (barely matters): stats.light_damage 25.9 != 22.5)
INTEGRATED CRAFTING GATES: FAIL (42/43 passed, 427 ms)
(tail)
  [PASS] [C7] LootRoller edge cases & NaN/Inf fallback hashes deterministic & distinct
-- Gate C8: Per-Slot (slot, seq) ID Minting, CommandOps & Format-3 SaveGame LDGR Round-Trip --
  [PASS] [C8] Per-slot (slot, seq) item ID minting: 10/10 unique >2^53 $i64 IDs, exact (slot, seq) decoding & Slot 1 100%% independent of Slot 0 mints
  [PASS] [C8] CommandOps & GameCommand dispatch (&'craft' + &'give_item' + registered crafting ops) verified
  [PASS] [C8] Format-3 SaveGame LDGR direct write/validate/read round-trip bit-identical (slot0=6aeb128d1f5cb006, slot1=a5958093c9826536)
  [PASS] [C8] GameSession Format-3 .rlmsav LDGR subsystem round-trip bit-identical across both slots
CRAFTING_DIGEST=73461b7daa5928e4a5d65c84298a8b14f7dc15e3f7be0e6d68ac988d54c26cb3
INTEGRATED CRAFTING GATES: FAIL (42/43 passed, 427 ms)
```

**test_goldsmith_lapidary_integrated** (rc=0, 69 s)
```
=== GOLDSMITHS, LAPIDARIES & HALLMARKS SUMMARY: 30 passed, 0 failed (31129 ms) -> PASS ===
```

**test_horology_bells_integrated** (rc=0, 70 s)
```
=== HOROLOGY & BELL FOUNDRIES GATE SUMMARY: 26 passed, 0 failed (25500 ms) -> PASS ===
```

**test_item_loop** (rc=0, 39 s)
```
```

**test_items_valley_live** (rc=0, 145 s)
```
```

**test_luthiers_pipe_organs_integrated** (rc=0, 70 s)
```
=== LUTHIERS & CATHEDRAL PIPE-ORGANS GATE SUMMARY: 27 passed, 0 failed (25849 ms) -> PASS ===
```

**test_optics_integrated** (rc=0, 70 s)
```
=== OPTICS, SPYGLASSES & LIGHTHOUSES SUMMARY: 28 passed, 0 failed (27481 ms) -> PASS ===
```

**test_papermill_vellum_integrated** (rc=0, 63 s)
```
=== PAPERMILLS, VELLUM & BOOKBINDING GATE SUMMARY: 27 passed, 0 failed (22322 ms) -> PASS ===
```

**test_review_loot_provenance_text** (rc=0, 0 s)
```
RESULT: 2 passed, 0 failed
```

**test_royal_armoury_integrated** (rc=0, 31 s)
```
=== ROYAL ARMOURY GATE SUMMARY: 26 passed, 0 failed (26520 ms) -> PASS ===
```

**test_sculptor_foundry_integrated** (rc=0, 34 s)
```
=== MASTER SCULPTORS & BRONZE FOUNDRY GATE SUMMARY: 30 passed, 0 failed (25255 ms) -> PASS ===
```

**test_start_gear** (rc=0, 64 s)
```
```

**test_tannery_saddlery_integrated** (rc=0, 61 s)
```
=== TANNERY & SADDLERY GATE SUMMARY: 29 passed, 0 failed (24962 ms) -> PASS ===
```

**test_wheelwright_integrated** (rc=0, 55 s)
```
=== WHEELWRIGHT GATE SUMMARY: 30 passed, 0 failed (19155 ms) -> PASS ===
```

`test_site_dungeon_play` in two processes with `--seeds 2` over all 25 kinds: at its default of 8 seeds it needs some two hours here.
op_lint (Python): **pass**, 0 open operators, 89 worker entries.
**test_barrow_end BE2: red here twice, green on claude/one 022f03905 (10 of 10).** No fault of the light: the branch stands on b6d58511c and lacks 23 commits of claude/one, among them the one that makes this test expect `[@interact]` in place of `[E]`. The prompts given are the right ones; merging claude/one should turn it green (not run merged).

Parts named BASE_ ran on claude/one 022f03905. The plants eternal and still are red as they should be: eternal CL2 (also CL4, CL7), still DW3 and DW4.

**test_crafting_integrated C1: red on the base too** (claude/one 022f03905, the same three numbers): light_damage of worked examples C, F and G in examples.json (9.3, 11.8, 22.5) is not what craft_profile.gd gives now (11.3, 14.4, 25.9). Not the light's doing; somebody owns either the examples or the formula.

**data_tools 98 of 99: `mod_lint tests` is red through this branch.** test_spec_covers_every_open_data_file: `themes/fantasy/dungeons/watch.json`, which is new here, is not named in mod_lint's spec. It needs its line there.


