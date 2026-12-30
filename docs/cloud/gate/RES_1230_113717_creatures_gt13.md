# Result 1230_113717_creatures_gt13 (part, 1 to come, 11:44 UTC, by GT13)
- branch: claude/prod-creatures-halls @ c171c09f71; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 11:37 UTC: test_roost_beast, test_lord_rooms, test_creatures, test_lord_bodies, test_every_script_loads.** What is not named here is free.
- **3 pass, 1 not, 1 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 1


- **test_creatures, one row of 1465, KNOWN: the bake is behind its data.** BAKED: 36 creatures are stale, the three new lords among them, as on 7a0e9e44eb (GT11, RES_1230_005526). tools/creatures/bake_creatures.gd run on this commit is what the row asks for; no fault of a creature. Not run a second time.

Still to come: test_lord_rooms

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_roost_beast | c171c09f71 | PASS | 103 | 3.9 | 0 | 0 |
| test_lord_bodies | c171c09f71 | PASS | 69 | 3.2 | 2 | 0 |
| test_creatures | c171c09f71 | **red** | 268 | 3.2 | 2 | 0 |
| test_every_script_loads | c171c09f71 | PASS | 152 | 3.2 | 2 | 0 |

### test_creatures
```
  [FAIL] BAKED :: every creature is baked from its present data - 168 baked, stale ["black_dog", "blight_hound", "boar", "boss_obsidian_warden", "boss_pillar_troll", "boss_roost_dragon", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revena
```
