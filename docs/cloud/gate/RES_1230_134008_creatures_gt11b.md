# Result 1230_134008_creatures_gt11b (part, 1 to come, 14:04 UTC, by GT11's second session)
- branch: claude/prod-creatures-b13 @ 113e372b71; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 13:42 UTC: the suites named here; what nobody has named is free.

Still to come: test_creatures

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_beast_warns | 113e372b71 | pass | 33 | 3.2 | 0 | 0 | 2 |
| test_creatures | 113e372b71 | RED | 233 | 3.1 | 0 | 2 | 2 |

### test_creatures, run 1: RED (exit 10)
```
[FAIL] BUILD :: charcoal_outlaws builds - 12908 triangles, 21 bones, atlas 576, 12 clips, 1.93 m high
[FAIL] MIRROR :: charcoal_outlaws: left and right are one shape reflected - 17 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 1.6184 voxels
[FAIL] FLOOR :: charcoal_outlaws: no part of it is in the ground - lowest -257.1 mm ["rest: pot1 257 mm"]
[FAIL] BUILD :: dust_devil builds - 13060 triangles, 18 bones, atlas 576, 13 clips, 3.61 m high
[FAIL] MIRROR :: dust_devil: left and right are one shape reflected - 3 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 27.2585 voxels
[FAIL] BUILD :: giant_scorpion builds - 44492 triangles, 50 bones, atlas 608, 13 clips, 1.14 m high
[FAIL] MIRROR :: giant_scorpion: left and right are one shape reflected - 117 pairs, worst vertex 0.00000, joint 1.07703, middle parts off centre 9.8968 voxels
[FAIL] BUILD :: harpy_flock builds - 5060 triangles, 33 bones, atlas 576, 14 clips, 1.54 m high
[FAIL] MIRROR :: harpy_flock: left and right are one shape reflected - 60 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 6.9626 voxels
[FAIL] BAKED :: every creature is baked from its present data - 168 baked, stale ["black_dog", "blight_hound", "boar", "boss_obsidian_warden", "boss_pillar_troll", "boss_roost_dragon", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "charcoal_outlaws", "cow", "deer", "dire_boar", "dog", "dust_devil", "fox", "giant_scorpion", "goat", "harpy_flock", "hyena_spirit", "jaguar", "
--- last lines
  [PASS] BACK :: a horse at -0.8 m/s, turning 0.4: its planted feet stay where they are - a foot on the ground goes 0.05 m/s over it
  [PASS] BACK :: feet stepping the wrong way are seen - 1.60 m/s
  [PASS] ORPHANS :: no orphan nodes - orphans=0
SUMMARY 1482/1492
```
