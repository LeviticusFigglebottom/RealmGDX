# Result 1230_135706_creatures_gt11 (final, 14:18 UTC, by GT11)
- branch: claude/prod-creatures-b13 @ a7e889b9; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **3 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 13:59 UTC: all four suites.**

- test_beast_warns, test_wild_monsters, test_every_script_loads: green.
- **test_creatures: 16 red rows, twice the same: 15 are the seven new bodies, one is BAKED** (43 of 168 creatures are not baked from their present data; GT11b counted 36 on this lane's earlier 1230_005526: a new bake is due). They build and animate; they are larger than the test allows a monster (14,000 triangles if fine, 4,200 if not, 24,000 if `grand`; atlas 448, `grand` 896):
  - giant_scorpion: **44,492 triangles** (over even `grand`) and atlas 608; vrykolakas atlas 480; charcoal_outlaws, dust_devil, harpy_flock atlas 576; bone_coyote 4,892 and satyr_band 10,560 triangles, both over the 4,200 of a body that is not `fine`.
  - MIRROR: middle parts off centre by 0.6 (satyr_band) to 27 voxels (dust_devil); if they are meant crooked, the row needs to know it. **giant_scorpion has a joint that is not mirrored (1.077 voxels)**: that one looks like a slip.
  - **FLOOR: charcoal_outlaws' smoke pot (pot1) hangs 257 mm in the ground at rest.** This a player would see.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_beast_warns | a7e889b9 | pass | 37 | 3.2 | 0 | 0 | 2 |
| test_wild_monsters | a7e889b9 | pass | 75 | 3.2 | 0 | 0 | 2 |
| test_every_script_loads | a7e889b9 | pass | 142 | 3.2 | 0 | 0 | 2 |
| test_creatures | a7e889b9 | **FAIL** rc=16 | 260 | 3.1 | 0 | 1 | 2 |
| test_creatures (again, alone) | a7e889b9 | **FAIL** rc=16 | 241 | 3.1 | 0 | 1 | 0 |

**test_creatures** @ a7e889b9 (rc=16, 260 s)
```
  [FAIL] BUILD :: bone_coyote builds - 4892 triangles, 31 bones, atlas 256, 13 clips, 1.11 m high
  [FAIL] MIRROR :: bone_coyote: left and right are one shape reflected - 67 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 1.2000 voxels
  [FAIL] BUILD :: charcoal_outlaws builds - 12908 triangles, 21 bones, atlas 576, 12 clips, 1.93 m high
  [FAIL] MIRROR :: charcoal_outlaws: left and right are one shape reflected - 17 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 1.6184 voxels
  [FAIL] FLOOR :: charcoal_outlaws: no part of it is in the ground - lowest -257.1 mm ["rest: pot1 257 mm"]
  [FAIL] BUILD :: dust_devil builds - 13060 triangles, 18 bones, atlas 576, 13 clips, 3.61 m high
  [FAIL] MIRROR :: dust_devil: left and right are one shape reflected - 3 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 27.2585 voxels
  [FAIL] BUILD :: giant_scorpion builds - 44492 triangles, 50 bones, atlas 608, 13 clips, 1.14 m high
  [FAIL] MIRROR :: giant_scorpion: left and right are one shape reflected - 117 pairs, worst vertex 0.00000, joint 1.07703, middle parts off centre 9.8968 voxels
  [FAIL] BUILD :: harpy_flock builds - 5060 triangles, 33 bones, atlas 576, 14 clips, 1.54 m high
  [FAIL] MIRROR :: harpy_flock: left and right are one shape reflected - 60 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 6.9626 voxels
  [FAIL] BUILD :: satyr_band builds - 10560 triangles, 24 bones, atlas 384, 12 clips, 1.81 m high
  [FAIL] MIRROR :: satyr_band: left and right are one shape reflected - 84 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 0.5819 voxels
  [FAIL] BUILD :: vrykolakas builds - 7404 triangles, 19 bones, atlas 480, 14 clips, 1.70 m high
  [FAIL] MIRROR :: vrykolakas: left and right are one shape reflected - 34 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 8.4116 voxels
  [FAIL] BAKED :: every creature is baked from its present data - 168 baked, stale ["black_dog", "blight_hound", "boar", "bone_coyote", "boss_obsidian_warden", "boss_pillar_troll", "boss_roost_dragon", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "charcoal_outlaws", "cow", "deer", "dire_boar", "dog", "dust_devil", "fox", "giant_scorpion", "goat", "harpy_flock", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "otter", "pig", "satyr_band", "sheep", "stag", "vrykolakas", "were_jaguar", "wild_boar", "wild_boar_young", "wolf"] (run tools/creatures/bake_creatures.gd)
```

**test_creatures (again, alone)** @ a7e889b9 (rc=16, 241 s)
```
  [FAIL] BUILD :: bone_coyote builds - 4892 triangles, 31 bones, atlas 256, 13 clips, 1.11 m high
  [FAIL] MIRROR :: bone_coyote: left and right are one shape reflected - 67 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 1.2000 voxels
  [FAIL] BUILD :: charcoal_outlaws builds - 12908 triangles, 21 bones, atlas 576, 12 clips, 1.93 m high
  [FAIL] MIRROR :: charcoal_outlaws: left and right are one shape reflected - 17 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 1.6184 voxels
  [FAIL] FLOOR :: charcoal_outlaws: no part of it is in the ground - lowest -257.1 mm ["rest: pot1 257 mm"]
  [FAIL] BUILD :: dust_devil builds - 13060 triangles, 18 bones, atlas 576, 13 clips, 3.61 m high
  [FAIL] MIRROR :: dust_devil: left and right are one shape reflected - 3 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 27.2585 voxels
  [FAIL] BUILD :: giant_scorpion builds - 44492 triangles, 50 bones, atlas 608, 13 clips, 1.14 m high
  [FAIL] MIRROR :: giant_scorpion: left and right are one shape reflected - 117 pairs, worst vertex 0.00000, joint 1.07703, middle parts off centre 9.8968 voxels
  [FAIL] BUILD :: harpy_flock builds - 5060 triangles, 33 bones, atlas 576, 14 clips, 1.54 m high
  [FAIL] MIRROR :: harpy_flock: left and right are one shape reflected - 60 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 6.9626 voxels
  [FAIL] BUILD :: satyr_band builds - 10560 triangles, 24 bones, atlas 384, 12 clips, 1.81 m high
  [FAIL] MIRROR :: satyr_band: left and right are one shape reflected - 84 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 0.5819 voxels
  [FAIL] BUILD :: vrykolakas builds - 7404 triangles, 19 bones, atlas 480, 14 clips, 1.70 m high
  [FAIL] MIRROR :: vrykolakas: left and right are one shape reflected - 34 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 8.4116 voxels
  [FAIL] BAKED :: every creature is baked from its present data - 168 baked, stale ["black_dog", "blight_hound", "boar", "bone_coyote", "boss_obsidian_warden", "boss_pillar_troll", "boss_roost_dragon", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "charcoal_outlaws", "cow", "deer", "dire_boar", "dog", "dust_devil", "fox", "giant_scorpion", "goat", "harpy_flock", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "otter", "pig", "satyr_band", "sheep", "stag", "vrykolakas", "were_jaguar", "wild_boar", "wild_boar_young", "wolf"] (run tools/creatures/bake_creatures.gd)
```
