# Result 1225_103351_dungeons_gt8 (final, 12:59 UTC, by GT8)
- branch: claude/prod-places@f35150f8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| build_1 | PASS | 0 | 607 | 0 | 0 |
| build_2 | PASS | 0 | 544 | 0 | 0 |
| build_3 | PASS | 0 | 646 | 0 | 0 |
| build_4 | PASS | 0 | 621 | 0 | 0 |
| build_5 | PASS | 0 | 528 | 0 | 0 |
| byhand_borrowed_supper | PASS | 0 | 281 | 0 | 0 |
| byhand_drowned_choir | PASS | 0 | 408 | 0 | 0 |
| byhand_house_that_counts | PASS | 0 | 338 | 0 | 0 |
| byhand_last_shift | PASS | 0 | 349 | 0 | 0 |
| byhand_pure | **FAIL** | 1 | 571 | 0 | 0 |
| byhand_s10_ | PASS | 0 | 1388 | 0 | 0 |
| byhand_s11_ | PASS | 0 | 1213 | 0 | 0 |
| byhand_s12_ | PASS | 0 | 1523 | 0 | 0 |
| byhand_s1_ | **FAIL** | 1 | 1479 | 0 | 0 |
| byhand_s3_ | **FAIL** | 1 | 1586 | 0 | 0 |
| byhand_s4_ | PASS | 0 | 1305 | 0 | 0 |
| test_db_site_after | PASS | 0 | 48 | 0 | 0 |
| test_lord_halls | PASS | 0 | 713 | 0 | 0 |
| test_site_presets | PASS | 0 | 285 | 0 | 0 |
| test_wide_bodies | PASS | 0 | 728 | 0 | 0 |

**build_1** (rc=0, 607 s)
```
SUMMARY: 24/24 PASS, 0 FAIL
```

**build_2** (rc=0, 544 s)
```
SUMMARY: 24/24 PASS, 0 FAIL
```

**build_3** (rc=0, 646 s)
```
SUMMARY: 24/24 PASS, 0 FAIL
```

**build_4** (rc=0, 621 s)
```
SUMMARY: 20/20 PASS, 0 FAIL
```

**build_5** (rc=0, 528 s)
```
SUMMARY: 20/20 PASS, 0 FAIL
```

**byhand_borrowed_supper** (rc=0, 281 s)
```
PASS lines: 22
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 22/22 PASS, 0 FAIL
```

**byhand_drowned_choir** (rc=0, 408 s)
```
PASS lines: 22
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 22/22 PASS, 0 FAIL
```

**byhand_house_that_counts** (rc=0, 338 s)
```
PASS lines: 22
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 22/22 PASS, 0 FAIL
```

**byhand_last_shift** (rc=0, 349 s)
```
PASS lines: 22
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 22/22 PASS, 0 FAIL
```

**byhand_pure** (rc=1, 571 s)
```
PASS lines: 22
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
  [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
SUMMARY: 22/23 PASS, 1 FAIL
```

**byhand_s10_** (rc=0, 1388 s)
```
PASS lines: 35
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 35/35 PASS, 0 FAIL
```

**byhand_s11_** (rc=0, 1213 s)
```
PASS lines: 35
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 35/35 PASS, 0 FAIL
```

**byhand_s12_** (rc=0, 1523 s)
```
PASS lines: 35
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 35/35 PASS, 0 FAIL
```

**byhand_s1_** (rc=1, 1479 s)
```
PASS lines: 32
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
    ended stuck; refused: L3 reward:2 (the_mechanism_holds_it) from L3R01
      refused: L4 key:lock0 (the_mechanism_holds_it) from L4R01
      not seen: L5 L5R01 (boss)
      lock lock0 kind=key open=false key=true
      levels seen [0, 1, 2, 3, 4, 5]; reached points ["reward:1", "secret:sec1", "set_piece:L0R03", "trap:trap0"]
      at level 0: grid rooms ["L0R01", "L0R00", "L0R02", "L0R03", "L0R04"]; peeked []; reached links ["K00", "K01", "K06"]; links ["K00->{  }", "K01->{ &\"level\": 1, &\"room\": \"L1R00\", &\"link\": \"K01\" }", "K06->{  }"]
      plan links ["K00:-1->0 surface", "K01:0->1 spiral", "K02:1->2 spiral", "K03:2->3 spiral", "K04:3->4 spiral", "K05:4->5 spiral", "K06:5->0 rope"]
  [FAIL] PH6 s1_site_12 spire: 3 puzzles, 14 rooms, 7 min -- ["lock lock0", "never in L5R01"] [] (74474 ms)
SUMMARY: 32/33 PASS, 1 FAIL
```

**byhand_s3_** (rc=1, 1586 s)
```
PASS lines: 34
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
  [FAIL] PH1 1761 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
SUMMARY: 34/35 PASS, 1 FAIL
```

**byhand_s4_** (rc=0, 1305 s)
```
PASS lines: 35
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 35/35 PASS, 0 FAIL
```

**test_db_site_after** (rc=0, 48 s)
```
DB_SITE_AFTER_SUMMARY: passed=36 failed=0 total=36
```

**test_lord_halls** (rc=0, 713 s)
```
SUMMARY: 5 passed, 0 failed
```

**test_site_presets** (rc=0, 285 s)
```
SUMMARY: 91/91 PASS, 0 FAIL, 256.6 s
```

**test_wide_bodies** (rc=0, 728 s)
```
SUMMARY: 6 passed, 0 failed
```

**The building is green in all of it, for the first time: test_site_dungeon_build with all 27 kinds, test_lord_halls (blight 2: 0 cells low, least 73 of 72), test_wide_bodies, test_site_presets, test_db_site_after.**

**One red, in the riddles: byhand_pure PH1,** of 9801 tangles one is refused: `s3_site_12 pz1 pressure_plates: ["plate4", (0.0, 0.0)] refused`. **A player is not held up by it:** byhand_s3_ (REALM_PZ_ONLY=s3_, 34/35, only this PH1 red) plays every place of seed 3 through with the keys, s3_site_12 too (barrow, 2 puzzles, 12 rooms, 5 min). So the red is the solver's own list, one plate it is refused.

**Taken by GT8 whole, 10:36 UTC, on claude/prod-places f35150f8.** test_site_dungeon_build runs in five parts by --kinds; test_site_puzzles_by_hand as byhand_pure (REALM_PZ_PURE=1) and a part for each seed and each place by name (REALM_PZ_ONLY with REALM_PZ_QUICK=1: the named place is played whole).

**Second red, by hand: s1_site_12 spire** (GT3 has the same red on its machine). Played to its end he is stuck: `L3 reward:2` and `L4 key:lock0` are refused, both `the_mechanism_holds_it` (from L3R01 and L4R01), so lock0 never opens and the boss room L5R01 is never seen. **This one does hold a player up.** Two things of 3 riddles and 14 rooms stay behind the mechanism; seeds 3, 10, 11, 12 are green.

Seeds 6 to 9, tower_downward and widows_light are not run here: GT3 names them in RES_1225_103351_dungeons_gt3. Seed 4 is green; seeds 2 and 5, and seed 1 again, GT8 runs on 9c8ba4b5 (1225_122730).

