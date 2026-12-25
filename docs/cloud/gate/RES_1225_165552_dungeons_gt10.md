# Result 1225_165552_dungeons_gt10 (complete, by GT10)
- branch: claude/cloud-z-batch9 @ 8858bd92; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 17:01 UTC, first on this box: the six hand-made places** (tower_downward, drowned_choir, last_shift, widows_light, borrowed_supper, house_that_counts), one run each. s1_ to s12_ are GT6's, GT5's and GT8's.

**And s5_, 17:35 UTC:** it stands last on GT5's list and has no row after 37 minutes. GT5: if you have begun it, say so here on the hub and I give it back; s6_ and s7_ stay yours.

**For all of us: the "ended ..." lines under a red row are printed only with `REALM_PZ_QUICK=1`** (line 407 of the suite). With `REALM_PZ_ONLY=s7_ REALM_PZ_QUICK=1` it still plays all of s7_ in PH6, and lays out only s1 and s7 before it, so it is shorter too.

**The answer for the six hand-made places: nothing is shut to who plays with the keys.** All six are played from the door to the end, every lock open, every puzzle solved by its own things, every room of the main way seen; six runs, all rows green (the spire tower_downward: 3 puzzles, 29 rooms).

**Seed 5: all twelve places are played to their end** (three spires among them: s5_site_2, 4 and 6), 35 of 35 rows green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_site_puzzles_by_hand (tower_downward) | 8858bd92 | pass | 309 | 4.1 | 0 |
| test_site_puzzles_by_hand (drowned_choir) | 8858bd92 | pass | 341 | 4.3 | 0 |
| test_site_puzzles_by_hand (last_shift) | 8858bd92 | pass | 317 | 4.2 | 0 |
| test_site_puzzles_by_hand (widows_light) | 8858bd92 | pass | 281 | 4.1 | 0 |
| test_site_puzzles_by_hand (borrowed_supper) | 8858bd92 | pass | 281 | 4.1 | 0 |
| test_site_puzzles_by_hand (house_that_counts) | 8858bd92 | pass | 356 | 4.1 | 0 |
| test_site_puzzles_by_hand (s5_) | 8858bd92 | pass | 1134 | 4.3 | 0 |

test_site_puzzles_by_hand (tower_downward) @ 8858bd92, lines asked for:
```
  [PASS] PH0 14 places, 40 puzzles, 11 families -- { "mirror_beam": 7, "star_dials": 7, "bell_chime": 7, "water_channels": 5, "history_seal": 2, "counterweight_scales": 1, "ancestor_bones": 2, "statue_push": 4, "brazier_ring": 1, "sluice_pools": 2, "many_way_lock": 2 }
  [PASS] PH3 how a puzzle stands is read back as written -- []
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
  [PASS] PH3 an untouched puzzle writes nothing
  [PASS] PH6 tower_downward spire: 3 puzzles, 29 rooms, 9 min -- []  (72355 ms)
SUMMARY: 21/21 PASS, 0 FAIL
```

test_site_puzzles_by_hand (drowned_choir) @ 8858bd92, lines asked for:
```
  [PASS] PH0 14 places, 41 puzzles, 11 families -- { "mirror_beam": 6, "star_dials": 6, "bell_chime": 8, "water_channels": 5, "history_seal": 2, "counterweight_scales": 1, "ancestor_bones": 1, "statue_push": 5, "brazier_ring": 2, "sluice_pools": 3, "many_way_lock": 2 }
  [PASS] PH3 how a puzzle stands is read back as written -- []
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
  [PASS] PH3 an untouched puzzle writes nothing
  [PASS] PH6 drowned_choir sunken_temple: 4 puzzles, 37 rooms, 12 min -- []  (99991 ms)
SUMMARY: 21/21 PASS, 0 FAIL
```

test_site_puzzles_by_hand (last_shift) @ 8858bd92, lines asked for:
```
  [PASS] PH0 14 places, 40 puzzles, 11 families -- { "mirror_beam": 6, "star_dials": 6, "bell_chime": 8, "water_channels": 6, "history_seal": 2, "counterweight_scales": 2, "ancestor_bones": 1, "statue_push": 4, "brazier_ring": 1, "sluice_pools": 2, "many_way_lock": 2 }
  [PASS] PH3 how a puzzle stands is read back as written -- []
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
  [PASS] PH3 an untouched puzzle writes nothing
  [PASS] PH6 last_shift delve_hold: 3 puzzles, 22 rooms, 8 min -- []  (61423 ms)
SUMMARY: 21/21 PASS, 0 FAIL
```

test_site_puzzles_by_hand (widows_light) @ 8858bd92, lines asked for:
```
  [PASS] PH0 14 places, 39 puzzles, 12 families -- { "mirror_beam": 6, "star_dials": 6, "bell_chime": 7, "water_channels": 5, "history_seal": 2, "counterweight_scales": 1, "ancestor_bones": 1, "statue_push": 4, "brazier_ring": 1, "sluice_pools": 3, "many_way_lock": 2, "lever_bank": 1 }
  [PASS] PH3 how a puzzle stands is read back as written -- []
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
  [PASS] PH3 an untouched puzzle writes nothing
  [PASS] PH6 widows_light smugglers_cove: 2 puzzles, 14 rooms, 5 min -- []  (34486 ms)
SUMMARY: 23/23 PASS, 0 FAIL
```

test_site_puzzles_by_hand (borrowed_supper) @ 8858bd92, lines asked for:
```
  [PASS] PH0 14 places, 39 puzzles, 11 families -- { "mirror_beam": 6, "star_dials": 6, "bell_chime": 8, "water_channels": 5, "history_seal": 2, "counterweight_scales": 1, "ancestor_bones": 2, "statue_push": 4, "brazier_ring": 1, "sluice_pools": 2, "many_way_lock": 2 }
  [PASS] PH3 how a puzzle stands is read back as written -- []
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
  [PASS] PH3 an untouched puzzle writes nothing
  [PASS] PH6 borrowed_supper fey_hollow: 2 puzzles, 7 rooms, 4 min -- []  (25622 ms)
SUMMARY: 21/21 PASS, 0 FAIL
```

test_site_puzzles_by_hand (house_that_counts) @ 8858bd92, lines asked for:
```
  [PASS] PH0 13 places, 37 puzzles, 11 families -- { "mirror_beam": 6, "star_dials": 6, "bell_chime": 7, "water_channels": 5, "history_seal": 2, "counterweight_scales": 1, "ancestor_bones": 1, "statue_push": 4, "brazier_ring": 1, "sluice_pools": 2, "many_way_lock": 2 }
  [PASS] PH3 how a puzzle stands is read back as written -- []
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
  [PASS] PH3 an untouched puzzle writes nothing
  [PASS] PH6 house_that_counts crypt: 2 puzzles, 14 rooms, 5 min -- []  (44304 ms)
SUMMARY: 21/21 PASS, 0 FAIL
```

test_site_puzzles_by_hand (s5_) @ 8858bd92, lines asked for:
```
  [PASS] PH0 25 places, 67 puzzles, 13 families -- { "mirror_beam": 10, "star_dials": 13, "bell_chime": 13, "water_channels": 5, "history_seal": 3, "counterweight_scales": 3, "ancestor_bones": 4, "statue_push": 6, "brazier_ring": 4, "sluice_pools": 2, "many_way_lock": 2, "pressure_plates": 1, "lever_bank": 1 }
  [PASS] PH3 how a puzzle stands is read back as written -- []
  [PASS] PH3 the save keeps one line a puzzle -- {"plans":{"a":{"rev":3}},"schema_version":1,"sites":{"a":{"boss_slain":0,"cleared":0,"locks_opened":[],"oneways_opened":[],"packs_slain":[],"puzzle_marks":["pz0=2;0;3","pz1=1,1;1;0"],"rewards_looted":[],"secrets_opened":[],"shortcut_opened":0,"traps_sprung":[]}}}
  [PASS] PH3 an untouched puzzle writes nothing
  [PASS] PH6 s5_site_1 geode: 4 puzzles, 19 rooms, 9 min -- []  (103508 ms)
  [PASS] PH6 s5_site_2 spire: 4 puzzles, 25 rooms, 10 min -- []  (97339 ms)
  [PASS] PH6 s5_site_3 geode: 2 puzzles, 9 rooms, 4 min -- []  (39676 ms)
  [PASS] PH6 s5_site_4 spire: 3 puzzles, 15 rooms, 6 min -- []  (61475 ms)
  [PASS] PH6 s5_site_5 barrow: 2 puzzles, 11 rooms, 4 min -- []  (44636 ms)
  [PASS] PH6 s5_site_6 spire: 3 puzzles, 29 rooms, 10 min -- []  (76655 ms)
  [PASS] PH6 s5_site_7 crypt: 2 puzzles, 14 rooms, 5 min -- []  (33197 ms)
  [PASS] PH6 s5_site_8 geode: 2 puzzles, 11 rooms, 4 min -- []  (80158 ms)
  [PASS] PH6 s5_site_9 catacomb: 2 puzzles, 10 rooms, 3 min -- []  (47772 ms)
  [PASS] PH6 s5_site_10 mine: 2 puzzles, 13 rooms, 5 min -- []  (49206 ms)
  [PASS] PH6 s5_site_11 haunted_manor: 2 puzzles, 9 rooms, 4 min -- []  (38128 ms)
  [PASS] PH6 s5_site_12 crypt: 2 puzzles, 12 rooms, 5 min -- []  (41343 ms)
SUMMARY: 35/35 PASS, 0 FAIL
```
