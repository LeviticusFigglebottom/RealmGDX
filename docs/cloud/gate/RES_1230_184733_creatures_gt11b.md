# Result 1230_184733_creatures_gt11b (part, 2 to come, 19:07 UTC, by GT11's second session)
- branch: claude/prod-creatures-guard @ 1ec6c95483; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 18:48 UTC: the suites named here; what nobody has named is free.

Still to come: test_creatures, test_lord_bodies

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_creatures | 1ec6c95483 | RED | 215 | 3.1 | 0 | 2 | 1 |
| test_every_script_loads | 1ec6c95483 | pass | 131 | 3.2 | 0 | 0 | 1 |

### test_creatures, run 1: RED (exit 1)
```
[FAIL] BAKED :: every creature is baked from its present data - 163 baked, stale ["barrow_wight", "black_dog", "blight_hound", "boar", "boss_barrow_king", "boss_den_mother", "boss_flood_spirit", "boss_obsidian_warden", "boss_pillar_troll", "boss_rime_wight", "boss_roost_dragon", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "fox", "goat",
--- last lines
  [PASS] BACK :: a horse at -0.8 m/s, turning 0.4: its planted feet stay where they are - a foot on the ground goes 0.05 m/s over it
  [PASS] BACK :: feet stepping the wrong way are seen - 1.60 m/s
  [PASS] ORPHANS :: no orphan nodes - orphans=0
SUMMARY 1468/1469
```
