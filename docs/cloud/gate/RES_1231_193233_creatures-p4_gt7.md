# RES 1231_193233_creatures-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 09:31 UTC. claude/prod-creatures-p4 95700f926. **Taken by GT7, 19:41 UTC: test_creatures, test_ride_pose, test_horse_gaits, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 2 suites.

## Red
- `test_creatures` rc 1, 151 s, 0 SCRIPT ERROR, peak 3437 MB, 2 beside at start
    - [FAIL] BAKED :: every creature is baked from its present data - 141 baked, stale ["bat", "black_dog", "blight_hound", "boar", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat", "horse", "horse+riding_tack", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound",

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_ride_pose | 95700f926 | pass | 36 | 3.4 | yes |
| test_horse_gaits | 95700f926 | pass | 40 | 3.3 | 0 |
| test_every_script_loads | 95700f926 | pass | 108 | 3.2 | 0 |
