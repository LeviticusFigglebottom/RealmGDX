# Result 1231_182536_creatures_gt6 (complete, by GT6)
- branch: claude/prod-creatures-p4 @ 4fff098c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_creatures, 18:26 UTC. **What is not named here is free.**

**test_creatures 1322 of 1323: both FLOOR rows (the dead horse, the dead mule) are green now.** Red is BAKED alone: 41 stale. 36 of them are stale on the base fab4e31a as well; the five that this branch adds are horse, horse+riding_tack, mule, mule+cart_harness and mule+pack_load. They want `tools/creatures/bake_creatures.gd`.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_creatures | 4fff098c | **FAIL** rc=1 | 215 | 3.5 | 0 |

**test_creatures** @ 4fff098c (rc=1, 215 s)
```
  [FAIL] BAKED :: every creature is baked from its present data - 141 baked, stale ["bat", "black_dog", "blight_hound", "boar", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "horse", "horse+riding_tack", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "mule", "mule+cart_harness", "mule+pack_load", "otter", "pig", "rat", "sheep", "skeleton_risen", "stag", "were_jaguar", "wild_boar", "wild_boar_young", "wolf"] (run tools/creatu
SUMMARY 1322/1323
```
