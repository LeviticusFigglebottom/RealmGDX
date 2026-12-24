# Result 1224_201330_dungeons_gt8 (final, 22:50 UTC, by GT8)
- branch: claude/prod-geode-blight@a30b3cc9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| op_and_lambda_lint | PASS | 0 | 145 | 0 | 0 |
| test_db_bosses_unit | PASS | 0 | 43 | 0 | 0 |
| test_db_judge | **FAIL** | 1 | 55 | 0 | 0 |
| test_db_kinds | **FAIL** | 1 | 52 | 0 | 0 |
| test_db_loot_rules | PASS | 0 | 1 | 0 | 0 |
| test_db_site_after | **FAIL** | 1 | 44 | 0 | 0 |
| test_site_puzzles | PASS | 0 | 128 | 0 | 0 |
| test_site_secrets | PASS | 0 | 61 | 0 | 0 |

**op_and_lambda_lint** (rc=0, 145 s)
```
78 passed in 23.47s
```

**test_db_bosses_unit** (rc=0, 43 s)
```
SUMMARY: 27/27 PASS, 0 FAIL
```

**test_db_judge** (rc=1, 55 s)
```
  [FAIL] [J0] a judge row for each of the 25 kinds, its boss lists the kind and offers the choice -- []
test_db_judge: 11 passed, 1 failed
(tail)
  [PASS] [J3] no two kinds more alike than 0.50, nor than 0.60 in shape, dwellers, hazards and puzzles (most alike: 0.46 blight~catacomb) -- []
  [PASS] [F1] a kind with no way out after the boss fails the check on every seed (6/6)
  [PASS] [F2] a way out that is only S's one-way door far from the boss fails WAY_OUT_LONG
  [PASS] [F3] a plan whose boss offers no such ending fails NO_CHOICE
  [PASS] [F4] a copy of the barrow with every room renamed is flagged alike (1.00)
  [PASS] [F4b] the same copy given another boss, moment, choice and way out is still flagged by its built parts (score 0.50, built 1.00)
  [PASS] [F5] a roost whose boss is a lich fails NOT_OWN_BOSS
test_db_judge: 11 passed, 1 failed
```

**test_db_kinds** (rc=1, 52 s)
```
  [FAIL] [K0] 25 kinds; the twelve new ones have entrance, mood, puzzles, programme, text, real species; size text clean -- 27 kinds, missing []
SUMMARY: 20/21 PASS, 1 FAIL
(tail)
  [PASS] [K4:siege_tunnel] 30 seeds x tiers 1-6 lint clean, every room of its own levels has one of its purposes -- 888 rooms
  [PASS] [K4:vault_library] 30 seeds x tiers 1-6 lint clean, every room of its own levels has one of its purposes -- 850 rooms
  [PASS] [F1] planted: a band without text is caught
  [PASS] [F2] planted: a kind without a_name is caught
  [PASS] [F3] planted: a 'den' of many rooms fails the lint (DEN_TOO_BIG)
  [PASS] [F4] planted: a kind no region POI maps to is caught
  [PASS] [F5] planted: a faction naming a missing species is caught
SUMMARY: 20/21 PASS, 1 FAIL
```

**test_db_loot_rules** (rc=0, 1 s)
```
SUMMARY: 15/15 PASS, 0 FAIL
```

**test_db_site_after** (rc=1, 44 s)
```
  [FAIL] A1 rules and theme lint clean; 27 of 27 kinds have their own table -- ["theme: kinds.geode.cleared -> resettled: who \'prospectors\' has no text"]
DB_SITE_AFTER_SUMMARY: passed=35 failed=1 total=36
(tail)
WARNING: ValleySession.load_valley: no ValleyDeeds
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] load_valley (res://scenes/valley/valley_session.gd:3420)
         [1] _session_part (res://world/dungeons/db/tests/test_db_site_after.gd:345)
         [2] _run (res://world/dungeons/db/tests/test_db_site_after.gd:249)
  [PASS] A10 the rows round-trip through the save file --  
DB_SITE_AFTER_SUMMARY: passed=35 failed=1 total=36
```

**test_site_puzzles** (rc=0, 128 s)
```
  [PASS] [T1] runtime under 90 s -- 65548 ms: the plans 18258, their riddles 18648, the proofs 10849
=== 25 passed, 0 failed ===
```

**test_site_secrets** (rc=0, 61 s)
```
=== SITE SECRETS: 90 passed, 0 failed (22189 ms) ===
```

**Taken by GT8, 20:47 UTC: test_site_puzzles, test_site_secrets, test_db_kinds, test_db_judge, test_db_bosses_unit, test_db_loot_rules, test_db_site_after, op_lint, lambda_lint.** GT7 has the rest.

- **test_db_site_after A1 is a real gap:** theme: kinds.geode.cleared -> resettled: who 'prospectors' has no text. All else in that suite is green.
- **test_db_judge J0 and test_db_kinds K0 are red only for the count:** 27 kinds where the rows ask for 25, nothing missing. As the request foresaw.

