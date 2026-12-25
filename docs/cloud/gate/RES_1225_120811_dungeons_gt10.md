# Result 1225_120811_dungeons_gt10 (part, 2 to come, by GT10)
- branch: claude/prod-mouths @ 0325cc40; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 12:08 UTC, whole, first on this box: test_mouths_walked with SEED=1, SEED=2 and SEED=3 (one run each).**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_mouths_walked (SEED_1) | 0325cc40 | pass | 586 | 5.7 | 0 |

test_mouths_walked (SEED_1) @ 0325cc40, lines asked for:
```
--- seed 1, the country of number 2, 12 mouths
     sacrificial_altar entrance_site_1: walked; longest held up 0.20 s
     haunted_manor entrance_site_2: walked; longest held up 0.23 s at (898.0, 60.95, -127.71)
     crypt entrance_site_3: walked; longest held up 0.12 s
     sinkhole entrance_site_4: walked; longest held up 0.08 s
     sacrificial_altar entrance_site_5: walked; longest held up 0.17 s
     abandoned_mine entrance_site_6: walked; longest held up 0.07 s
     ice_cave entrance_site_7: walked; longest held up 0.08 s
     monster_lair entrance_site_8: walked; longest held up 0.07 s
     barrow entrance_site_9: walked; longest held up 0.08 s
     sunken_temple entrance_site_10: walked; longest held up 0.08 s
     cave_mouth entrance_site_11: walked; longest held up 0.15 s
     ruined_tower entrance_site_12: walked; longest held up 0.23 s at (460.0, 41.55, -891.53)
ok   W1 12 of 12 mouths walked in and out by the forward key
ok   W1 never held up more than 0.23 s
ok   W2 W4 at the foot of 12 of 12 there is a prompt, the key takes him into that dungeon and out before the same mouth
ok   W3 the plant: a wall across the way is told
MOUTHS WALKED: PASS (4 checks, 0 failed)
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
