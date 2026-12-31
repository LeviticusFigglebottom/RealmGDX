# Result 1231_215717_creatures-p4_gt3 (FINAL, 22:02 UTC, by GT3)
- branch: claude/cloud-z-p4 @ f4d233cad; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**1475 of 1478. Three rows red, both lines uncut:**

```
[FAIL] FLOOR :: boss_roost_dragon: no part of it is in the ground - lowest -2581.4 mm ["leap: wing2b_l 2581 mm"]
[FAIL] BAKED :: every creature is baked from its present data - 201 kinds, stale ["barrow_wight", "bat", "black_dog", "blight_hound", "boar", "boss_barrow_king", "boss_den_mother", "boss_flood_spirit", "boss_obsidian_warden", "boss_pillar_troll", "boss_rime_wight", "boss_roost_dragon", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "horse", "horse+riding_tack", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "mule", "mule+cart_harness", "mule+pack_load", "otter", "pig", "rat", "sheep", "skeleton_risen", "stag", "were_jaguar", "wild_boar", "wild_boar_young", "wolf"] (run tools/creatures/bake_creatures.gd)
[FAIL] BAKED :: planted: one number changed in its data, and it is told
```

49 kinds are stale, 7 of them lords (boss_barrow_king, boss_den_mother, boss_flood_spirit, boss_obsidian_warden, boss_pillar_troll, boss_rime_wight, boss_roost_dragon). The planted BAKED row is red only with it: it wants the list to grow by one from none.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_creatures | **red** | 213 | 3.3 | 2 |

test_creatures:
```
  [FAIL] FLOOR :: boss_roost_dragon: no part of it is in the ground - lowest -2581.4 mm ["leap: wing2b_l 2581 mm"]
  [FAIL] BAKED :: every creature is baked from its present data - 201 kinds, stale ["barrow_wight", "bat", "black_dog", "blight_hound", "boar", "boss_barrow_king", "boss_den_mother", "boss_flood_spirit", "boss_obsidian_warden", "boss_pillar_troll", "boss_rime_wight", "boss_roost_dragon", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox"
  [FAIL] BAKED :: planted: one number changed in its data, and it is told
```
