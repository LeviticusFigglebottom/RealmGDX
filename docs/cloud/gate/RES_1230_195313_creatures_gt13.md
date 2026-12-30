# Result 1230_195313_creatures_gt13 (finished, 20:16 UTC, by GT13)
- branch: claude/prod-creatures-bakecheck @ 82822a1f63; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 19:57 UTC: test_creatures, test_every_script_loads, test_creature_model_turns.** What is not named here is free.
- **2 pass, 1 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 1


- **test_creatures: one row red, BAKED, 36 of 179 kinds stale** (named uncut above). Known, not new here: earlier runs of the lane had 33, 36, 39 and 43 stale. The other two BAKED rows hold: no number is too long to be read back alike, and one changed number is told. So the check itself works, and the bakes of these 36 want making again (tools/creatures/bake_creatures.gd) before a package is made of this commit. No repeat: it reads files, nothing in it hangs on time.

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_creatures | 82822a1f63 | **red** | 182 | 3.4 | 2 | 0 |
| test_creature_model_turns | 82822a1f63 | PASS | 59 | 3.4 | 2 | 0 |
| test_every_script_loads | 82822a1f63 | PASS | 164 | 3.1 | 1 | 0 |

### test_creatures
```
  [FAIL] BAKED :: every creature is baked from its present data - 179 kinds, stale ["bat", "black_dog", "blight_hound", "boar", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "otter"
```
