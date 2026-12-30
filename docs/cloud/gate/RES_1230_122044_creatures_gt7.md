# RES 1230_122044_creatures_gt7
- **FINAL**, GT7, 2026-12-30 15:36 UTC. claude/prod-creatures-b11-beasts 3a7d33c09. **Taken by GT7, 12:21 UTC: test_every_script_loads, test_vault_warden_body, test_hero_framing, test_big_foe_camera, test_creatures.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- `test_hero_framing` 13 of 13 green (it takes only 2 s), `test_vault_warden_body` and `test_every_script_loads` green.
- `test_big_foe_camera`: **two BC1 rows red of 190 figures looked at**; BC2 to BC6 and the planted lenses are green, the vault warden is right in the open and in a hall.
  - smuggler_queen (smugglers x1.35, open): nothing hidden from a sword's length, but chest to chest 5 of 36 wind-ups are; one in eight is allowed, so one fewer would pass.
  - gaoler (rot_hulk x1.00, open): 1 look of 198 hidden where none may be; chest to chest 2 of 30 is within the bar.
  - All of them are the left hand's weapon (`rear2 weapon_l`) with the lens at 0.8 m.
  - Better than 5c76941452 (GT13: 34 of 38, four BC1 rows; the serpent and the den mother are right now). On 9b2f3c6a0 (weapons-port8) and 7842b0fe7b (weapons-lens11) the suite is all green.
- `test_creatures`: **1318 of 1319; BAKED alone: 33 of 149 animals are not baked from their present data** (all the hounds, cats, bears, boars, deer and cattle, both mammoths, otter, kelpies and the like; the full list is below). Every other row is green. The commit needs `tools/creatures/bake_creatures.gd` run and its files with it; I bake nothing here.
  - full: [FAIL] BAKED :: every creature is baked from its present data - 149 baked, stale ["black_dog", "blight_hound", "boar", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "otter", "pig", "sheep", "stag", "were_jaguar", "wild_boar", "wild_boar_young", "wolf"] (run tools/creatures/bake_creatures.gd)

## Red
- `test_big_foe_camera` rc 2, 54 s, 0 SCRIPT ERROR, peak 3208 MB, 1 beside at start
    - [FAIL] BC1 :: smugglers x1.35 (smuggler_queen), 2.34 m, open: hidden 0 (chest to chest 5 of 36 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 210 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side 0 hidden at 0.8 m;
    - [FAIL] BC1 :: rot_hulk x1.00 (gaoler), 2.55 m, open: hidden 1 (chest to chest 2 of 30 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 198 free rear2 weapon_l 0.6 side -1 hidden at 0.8 m; free rear2 weapon_l 0.8 side -1 hidden at 0.8 m; free rear2 weapon_l 1.0 side -1 hidden at 0.8 m; looks up rear2 weapon_l 0.6 side -1 hidden at 0.8 m;
- `test_creatures` rc 1, 151 s, 0 SCRIPT ERROR, peak 3187 MB, 1 beside at start
    - [FAIL] BAKED :: every creature is baked from its present data - 149 baked, stale ["black_dog", "blight_hound", "boar", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "otter", "pig", "sheep", "stag", "we

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_vault_warden_body | 3a7d33c09 | pass | 36 | 3.2 | 0 |
| test_every_script_loads | 3a7d33c09 | pass | 115 | 3.2 | 0 |
| test_hero_framing | 3a7d33c09 | pass | 2 | 0.0 | 0 |
