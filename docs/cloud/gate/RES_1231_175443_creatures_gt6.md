# Result 1231_175443_creatures_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-creatures-p4 @ e8b0d16f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_creatures, test_beast_hunt, test_getting_on, test_every_script_loads, 17:57 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_creatures | e8b0d16f | **FAIL** rc=3 | 209 | 3.5 | 0 |
| test_every_script_loads | e8b0d16f | pass | 161 | 3.3 | 0 |

**test_creatures** @ e8b0d16f (rc=3, 209 s)
```
  [FAIL] FLOOR :: horse: no part of it is in the ground - lowest -37.5 mm ["dead: body 38 mm"]
  [FAIL] FLOOR :: mule: no part of it is in the ground - lowest -53.2 mm ["dead: ear_r 53 mm"]
  [FAIL] BAKED :: every creature is baked from its present data - 141 baked, stale ["bat", "black_dog", "blight_hound", "boar", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "horse", "horse+riding_tack", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "mule", "mule+cart_harness", "mule+pack_load", "otter", "pig", "rat", "sheep", "skeleton_risen", "stag", "were_jaguar", "wild_boar", "wild_boar_young", "wolf"] (run tools/creatu
SUMMARY 1320/1323
```
