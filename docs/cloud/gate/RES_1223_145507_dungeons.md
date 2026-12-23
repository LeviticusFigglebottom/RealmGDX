# Result 1223_145507_dungeons (final, 16:37 UTC, by GT8)
- branch: claude/prod-content@ca752673; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| loops | 0 | 101 | 0 | 0 |
| test_db_judge | 0 | 77 | 0 | 0 |
| test_db_kinds | 1 | 69 | 0 | 0 |
| test_site_content | 1 | 197 | 0 | 0 |
| test_site_dungeon_plan | 0 | 437 | 0 | 0 |
| test_site_kept | 0 | 2423 | 0 | 0 |
| test_site_presets | 0 | 286 | 0 | 0 |

All 178 rows whole: `RES_1223_145507_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**loops** (rc=0, 101 s)
```
151 rows
```

**test_db_judge** (rc=0, 77 s)
```
test_db_judge: 12 passed, 0 failed
```

**test_db_kinds** (rc=1, 69 s)
```
  [FAIL] [K0] 25 kinds; the twelve new ones have entrance, mood, puzzles, programme, text, real species; size text clean -- 25 kinds, missing ["den:rules"]
  [FAIL] [K2] dens at tier 1 only, 2-3 rooms on one level, no stair, lint clean; tiers read as named bands -- 97 dens, bad ["cave s5: 4 rooms 1 levels []", "cave s14: 4 rooms 1 levels []"], above tier 1 0, bands ["hold", "hold", "delve", "delve", "deep_delve", "deep_delve"]
SUMMARY: 19/21 PASS, 2 FAIL
```

**test_site_content** (rc=1, 197 s)
```
  [FAIL] SC1 2100 of 2100 plans fall short
  [FAIL] SC2 6 hand-made; borrowed_supper (hold): own 0 of 1; widows_light (hold): own 0 of 1; house_that_counts (hold): own 0 of 1; last_shift (hold): own 0 of 1; tower_downward (hold): own 0 of 1; drowned_choir (hold): own 0 of 1
SUMMARY test_site_content: 1 passed, 2 failed
27 rows
```

**test_site_dungeon_plan** (rc=0, 437 s)
```
  [PASS] [G:barrow] planted: an open way beside lock lock0 is told
  [PASS] [G:beast_nest] planted: an open way beside lock lock0 is told
  [PASS] [G:catacomb] planted: an open way beside lock lock0 is told
  [PASS] [G:cave] planted: an open way beside lock lock0 is told
  [PASS] [G:crypt] planted: an open way beside lock lock0 is told
  [PASS] [G:cult_shrine] planted: an open way beside lock lock0 is told
  [PASS] [G:delve_hold] planted: an open way beside lock lock0 is told
  [PASS] [G:dragon_roost] planted: an open way beside lock lock0 is told
  [PASS] [G:fey_hollow] planted: an open way beside lock lock0 is told
  [PASS] [G:flooded_depth] planted: an open way beside lock lock0 is told
  [PASS] [G:haunted_manor] planted: an open way beside lock lock0 is told
  [PASS] [G:ice_cavern] planted: an open way beside lock lock0 is told
  [PASS] [G:insect_hive] planted: an open way beside lock lock0 is told
  [PASS] [G:lair] planted: an open way beside lock lock0 is told
  [PASS] [G:lava_depth] planted: an open way beside lock lock0 is told
  [PASS] [G:mine] planted: an open way beside lock lock0 is told
  [PASS] [G:oubliette] planted: an open way beside lock lock0 is told
  [PASS] [G:ruin_hideout] planted: an open way beside lock lock0 is told
  [PASS] [G:sewer] planted: an open way beside lock lock0 is told
  [PASS] [G:siege_tunnel] planted: an open way beside lock lock0 is told
  [PASS] [G:smugglers_cove] planted: an open way beside lock lock0 is told
  [PASS] [G:spire] planted: an open way beside lock lock0 is told
  [PASS] [G:sunken_temple] planted: an open way beside lock lock0 is told
  [PASS] [G:vault_library] planted: an open way beside lock lock0 is told
  [PASS] [G:warren] planted: an open way beside lock lock0 is told
SUMMARY: 134/134 PASS, 0 FAIL
```

**test_site_kept** (rc=0, 2423 s)
```
SUMMARY test_site_kept: 16 passed, 0 failed
```

**test_site_presets** (rc=0, 286 s)
```
SUMMARY: 65/65 PASS, 0 FAIL, 253.4 s
```

**test_db_judge green. test_db_kinds 2 of 21 red,** the same as at 8cae4f82: K2 (some caves of tier 1 have 4 rooms, the test wants 2 or 3) and K0 (no size text for "den:rules").

**test_site_content:** lacking as before (own everywhere, riddles 350 and 150, families 398 and 270, hidden 1, ring 1 delve and 6 deep delves). "a plan takes 65 ms, the longest 1340 ms": the line names neither kind nor size of the longest. SC3 green.

**test_site_dungeon_plan: 134 of 134.**

test_site_presets: 65 of 65.

**test_site_kept: 16 of 16 green,** in 2423 s here (KE6 walks the old plans of two playtests): it needs a guard over 40 minutes beside three jobs.

In all: plan, kept, judge, presets green; content red for what waits for another branch; db_kinds 2 red here and mended on a6cbcbc2 (RES_1223_162514).


