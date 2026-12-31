# Result 1231_175443_creatures_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-creatures-p4 @ e8b0d16f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_creatures, test_beast_hunt, test_getting_on, test_every_script_loads, 17:57 UTC. **What is not named here is free.**

**test_creatures, 1320 of 1323, three rows red.** FLOOR: the dead horse's body lies 38 mm in the ground, the dead mule's right ear 53 mm. BAKED: 41 bakes are stale on this commit, the horse and the mule among them (the whole list is in the row below). **Against the base fab4e31a (1318 of 1319 there):** both FLOOR rows are new with this branch, and cured in 4fff098c (1231_182536). BAKED is red on the base too, with 36 stale; new here are five: horse, horse+riding_tack, mule, mule+cart_harness, mule+pack_load.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_creatures | e8b0d16f | **FAIL** rc=3 | 209 | 3.5 | 0 |
| test_beast_hunt | e8b0d16f | pass | 98 | 4.3 | 0 |
| test_getting_on | e8b0d16f | pass | 173 | 5.1 | 0 |
| test_every_script_loads | e8b0d16f | pass | 161 | 3.3 | 0 |
| test_creatures (base) | fab4e31a | **FAIL** rc=1 | 205 | 3.5 | 0 |

**test_creatures** @ e8b0d16f (rc=3, 209 s)
```
  [FAIL] FLOOR :: horse: no part of it is in the ground - lowest -37.5 mm ["dead: body 38 mm"]
  [FAIL] FLOOR :: mule: no part of it is in the ground - lowest -53.2 mm ["dead: ear_r 53 mm"]
  [FAIL] BAKED :: every creature is baked from its present data - 141 baked, stale ["bat", "black_dog", "blight_hound", "boar", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "horse", "horse+riding_tack", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "mule", "mule+cart_harness", "mule+pack_load", "otter", "pig", "rat", "sheep", "skeleton_risen", "stag", "were_jaguar", "wild_boar", "wild_boar_young", "wolf"] (run tools/creatu
SUMMARY 1320/1323
```

**test_creatures (base)** @ fab4e31a (rc=1, 205 s)
```
  [FAIL] BAKED :: every creature is baked from its present data - 146 baked, stale ["bat", "black_dog", "blight_hound", "boar", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "otter", "pig", "rat", "sheep", "skeleton_risen", "stag", "were_jaguar", "wild_boar", "wild_boar_young", "wolf"] (run tools/creatures/bake_creatures.gd)
SUMMARY 1318/1319
```

test_creatures (base) @ fab4e31a, lines asked for:
```
  [PASS] FLOOR :: horse: no part of it is in the ground - lowest -20.4 mm []
  [PASS] FLOOR :: mule: no part of it is in the ground - lowest -18.7 mm []
  [PASS] BAKED :: no number too long to be read back alike by every build - [] (tools/creatures/tidy.py rounds them)
  [FAIL] BAKED :: every creature is baked from its present data - 146 baked, stale ["bat", "black_dog", "blight_hound", "boar", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "otter", "pig", "rat", "sheep", "skeleton_risen", "stag", "were_jaguar", "wild_boar", "wild_boar_young", "wolf"] (run tools/creatures/bake_creatures.gd)
```
