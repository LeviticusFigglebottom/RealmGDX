# Result 1229_222413_lead-core-part1-end_gt8 (final, 30 December 06:45 UTC, by GT8)
- branch: claude/cloud-z-r29@6cde8006; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8, 03:53 UTC, of part 1 (GT3's), from its end upwards, rows 667 to 1081:** test_n_upland_e2e test_n_mixed_week_e2e test_n_villages_e2e test_db_posts test_w_table_live test_free_goal test_z_belorgard_fit test_keys_random_walk_3 test_story_play_wild_2 test_story_play_past_2 test_story_anchor_reach test_wild_country_places 

- **test_wild_country_places: NEW against 86ae59887d.** The prompt is empty where E, card and button all work: WC6 (the cairn, "Add a stone to the cairn" there) in both runs here, WC5 (the farmstead, "Call at the farmstead") in one of the two. Both are green on 86ae59887d. WC6 is red on fed5ee5cde as well, so one of the ten audited commits brought it. Both green on 11fb704d in one run; a73f4df054 then mends the test, which read the words in the step he stops in: no fault of the game, by the joining lane's finding.
- The other eleven are green.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| AGAIN_test_wild_country_places | **FAIL** | 1 | 679 | 0 | 1 |
| BASE86AE_test_wild_country_places | PASS | 0 | 681 | 0 | 1 |
| FED5EE5C_test_wild_country_places | **FAIL** | 1 | 700 | 0 | 1 |
| test_db_posts | PASS | 0 | 821 | 0 | 0 |
| test_free_goal | PASS | 0 | 335 | 0 | 1 |
| test_keys_random_walk_3 | PASS | 0 | 593 | 0 | 0 |
| test_n_mixed_week_e2e | PASS | 0 | 1641 | 0 | 1 |
| test_n_upland_e2e | PASS | 0 | 707 | 0 | 0 |
| test_n_villages_e2e | PASS | 0 | 251 | 0 | 1 |
| test_story_anchor_reach | PASS | 0 | 998 | 0 | 1 |
| test_story_play_past_2 | PASS | 0 | 567 | 0 | 0 |
| test_story_play_wild_2 | PASS | 0 | 970 | 0 | 0 |
| test_w_table_live | PASS | 0 | 390 | 0 | 0 |
| test_wild_country_places | **FAIL** | 1 | 699 | 0 | 1 |
| test_z_belorgard_fit | PASS | 0 | 1144 | 0 | 0 |

**AGAIN_test_wild_country_places** (rc=1, 679 s)
```
FAIL WC5 the farmstead: its prompt, its card, a button changes something  [{ "prompt": "", "target": "places:wc:farmstead:474_180", "card": "card:The farmstead", "pressed": "help(ok) ", "changed": ["purse 130 -> 135"], "text": "Hard, honest work. You are paid 5 copper and offered a seat by the fire.", "dist": 8.2, "at": "(476.0, 27.0, 172.0)", "id": "wc:farmstead:474_180" }]
FAIL WC6 a nature set piece (cairn): prompt, E, card, a button changes something  [{ "prompt": "", "target": "places:nat:cairn:419835", "card": "card:The cairn", "pressed": "add(ok) ", "changed": ["boons {  } -> { \"careful_step\": 1996 }"], "text": "Your stone sits well. Whoever comes after you in the snow will count one more. (Careful step: mud and snow hold you half as much.)", "kind": "cairn", "dist": 4.7, "reach": 5.0, "radius": 1.6 }]
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 80, "step": 4, "tp": 0, "code": 0 } | FallNet respawns 0]
test_wild_country_places: 6/8 passed, 0 skipped
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
(tail)
FAIL WC6 a nature set piece (cairn): prompt, E, card, a button changes something  [{ "prompt": "", "target": "places:nat:cairn:419835", "card": "card:The cairn", "pressed": "add(ok) ", "changed": ["boons {  } -> { \"careful_step\": 1996 }"], "text": "Your stone sits well. Whoever comes after you in 
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 80, "step": 4, "tp": 0, "code": 0 } | FallNet respawns 0]
  wall 638 s, clock d1 22:46
test_wild_country_places: 6/8 passed, 0 skipped
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**BASE86AE_test_wild_country_places** (rc=0, 681 s)
```
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 80, "step": 3, "tp": 0, "code": 0 } | FallNet respawns 0]
test_wild_country_places: 8/8 passed, 0 skipped
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
```

**FED5EE5C_test_wild_country_places** (rc=1, 700 s)
```
FAIL WC6 a nature set piece (cairn): prompt, E, card, a button changes something  [{ "prompt": "", "target": "places:nat:cairn:419835", "card": "card:The cairn", "pressed": "add(ok) ", "changed": ["boons {  } -> { \"careful_step\": 1996 }"], "text": "Your stone sits well. Whoever comes after you in the snow will count one more. (Careful step: mud and snow hold you half as much.)", "kind": "cairn", "dist": 4.7, "reach": 5.0, "radius": 1.6 }]
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 80, "step": 4, "tp": 0, "code": 0 } | FallNet respawns 0]
test_wild_country_places: 7/8 passed, 0 skipped
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
(tail)
FAIL WC6 a nature set piece (cairn): prompt, E, card, a button changes something  [{ "prompt": "", "target": "places:nat:cairn:419835", "card": "card:The cairn", "pressed": "add(ok) ", "changed": ["boons {  } -> { \"careful_step\": 1996 }"], "text": "Your stone sits well. Whoever comes after you in 
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 80, "step": 4, "tp": 0, "code": 0 } | FallNet respawns 0]
  wall 651 s, clock d1 22:51
test_wild_country_places: 7/8 passed, 0 skipped
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_db_posts** (rc=0, 821 s)
```
SUMMARY: 23/23 PASS, 0 FAIL (782842 ms)
```

**test_free_goal** (rc=0, 335 s)
```
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
```

**test_keys_random_walk_3** (rc=0, 593 s)
```
=== test_keys_come_back, flagon, alone 1 of 2: 7 passed, 0 failed ===
```

**test_n_mixed_week_e2e** (rc=0, 1641 s)
```
test_n_mixed_week_e2e: 7 passed, 0 failed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
```

**test_n_upland_e2e** (rc=0, 707 s)
```
test_n_upland_e2e: 10 passed, 0 failed
```

**test_n_villages_e2e** (rc=0, 251 s)
```
N_VILLAGES_E2E_SUMMARY: passed=6 failed=0
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
```

**test_story_anchor_reach** (rc=0, 998 s)
```
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
```

**test_story_play_past_2** (rc=0, 567 s)
```
PASS P7 0 SCRIPT ERROR  [[]]
```

**test_story_play_wild_2** (rc=0, 970 s)
```
PASS P7 0 SCRIPT ERROR  [[]]
```

**test_w_table_live** (rc=0, 390 s)
```
W TABLE: 26 passed, 0 failed
```

**test_wild_country_places** (rc=1, 699 s)
```
FAIL WC6 a nature set piece (cairn): prompt, E, card, a button changes something  [{ "prompt": "", "target": "places:nat:cairn:419835", "card": "card:The cairn", "pressed": "add(ok) ", "changed": ["boons {  } -> { \"careful_step\": 1996 }"], "text": "Your stone sits well. Whoever comes after you in the snow will count one more. (Careful step: mud and snow hold you half as much.)", "kind": "cairn", "dist": 4.7, "reach": 5.0, "radius": 1.6 }]
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 80, "step": 4, "tp": 0, "code": 0 } | FallNet respawns 0]
test_wild_country_places: 7/8 passed, 0 skipped
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
(tail)
FAIL WC6 a nature set piece (cairn): prompt, E, card, a button changes something  [{ "prompt": "", "target": "places:nat:cairn:419835", "card": "card:The cairn", "pressed": "add(ok) ", "changed": ["boons {  } -> { \"careful_step\": 1996 }"], "text": "Your stone sits well. Whoever comes after you in 
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 80, "step": 4, "tp": 0, "code": 0 } | FallNet respawns 0]
  wall 660 s, clock d1 22:49
test_wild_country_places: 7/8 passed, 0 skipped
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_z_belorgard_fit** (rc=0, 1144 s)
```
Z BELORGARD FIT: 9/9 passed
```
