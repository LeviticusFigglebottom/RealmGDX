# Result 1230_193658_creatures_gt11 (final, 19:50 UTC, by GT11)
- branch: claude/prod-creatures-oneturn @ 765494a0; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **4 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 19:39 UTC: test_creature_model_turns, test_creature_voices, test_wild_monsters, test_every_script_loads, test_creatures.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_creature_model_turns | 765494a0 | pass | 47 | 3.4 | 0 | 0 | 2 |
| test_creature_voices | 765494a0 | pass | 106 | 4.4 | 0 | 1 | 2 |
| test_wild_monsters | 765494a0 | pass | 73 | 3.3 | 0 | 0 | 2 |
| test_every_script_loads | 765494a0 | pass | 107 | 3.1 | 0 | 0 | 2 |
| test_creatures | 765494a0 | **FAIL** rc=1 | 140 | 3.4 | 0 | 1 | 2 |
| test_creatures (again) | 765494a0 | **FAIL** rc=1 | 137 | 3.4 | 0 | 1 | 1 |

**test_creatures** @ 765494a0 (rc=1, 140 s)
```
  [FAIL] BAKED :: every creature is baked from its present data - 146 baked, stale ["bat", "black_dog", "blight_hound", "boar", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "otter", "pig", "rat", "sheep", "skeleton_risen", "stag", "were_jaguar", "wild_boar", "wild_boar_young", "wolf"] (run tools/creatures/bake_creatures.gd)
```

**test_creatures (again)** @ 765494a0 (rc=1, 137 s)
```
  [FAIL] BAKED :: every creature is baked from its present data - 146 baked, stale ["bat", "black_dog", "blight_hound", "boar", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "otter", "pig", "rat", "sheep", "skeleton_risen", "stag", "were_jaguar", "wild_boar", "wild_boar_young", "wolf"] (run tools/creatures/bake_creatures.gd)
```
