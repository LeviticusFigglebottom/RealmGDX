# Result 1231_220409_creatures-p4_gt3 (part, 1 to come, 22:15 UTC, by GT3)
- branch: claude/prod-creatures-leap-p4 @ 3ec7e2ef9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_db_lord_roost.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_creatures: SUMMARY 1476/1478.** The FLOOR lines of the roost dragon and the BAKED lines, uncut (49 kinds stale):

```
[PASS] FLOOR :: boss_roost_dragon: no part of it is in the ground - lowest -303.9 mm []
[PASS] FLOOR :: boss_roost_dragon: it falls to the ground, not over it
[PASS] BAKED :: no number too long to be read back alike by every build - [] (tools/creatures/tidy.py rounds them)
[FAIL] BAKED :: every creature is baked from its present data - 201 kinds, stale ["barrow_wight", "bat", "black_dog", "blight_hound", "boar", "boss_barrow_king", "boss_den_mother", "boss_flood_spirit", "boss_obsidian_warden", "boss_pillar_troll", "boss_rime_wight", "boss_roost_dragon", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "horse", "horse+riding_tack", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "mule", "mule+cart_harness", "mule+pack_load", "otter", "pig", "rat", "sheep", "skeleton_risen", "stag", "were_jaguar", "wild_boar", "wild_boar_young", "wolf"] (run tools/creatures/bake_creatures.gd)
[FAIL] BAKED :: planted: one number changed in its data, and it is told
```

No other row is red.

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_creatures | **red** | 221 | 3.3 | 2 |
| test_lord_bodies | PASS | 107 | 3.4 | 2 |
| test_lord_rooms | PASS | 462 | 5.7 | 2 |
| test_roost_beast | PASS | 75 | 4.1 | 1 |

test_creatures:
```
  [FAIL] BAKED :: every creature is baked from its present data - 201 kinds, stale ["barrow_wight", "bat", "black_dog", "blight_hound", "boar", "boss_barrow_king", "boss_den_mother", "boss_flood_spirit", "boss_obsidian_warden", "boss_pillar_troll", "boss_rime_wight", "boss_roost_dragon", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox"
  [FAIL] BAKED :: planted: one number changed in its data, and it is told
```
