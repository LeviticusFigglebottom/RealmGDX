# Result 1230_135706_creatures_gt6 (complete, by GT6)
- branch: claude/prod-creatures-b13 @ a7e889b9; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_wild_monsters, test_creatures, test_beast_warns, test_every_script_loads, 14:00 UTC. **What is not named here is free.**

**test_creatures, 16 red:** BAKED (43 names stale) is the known one, the bake is behind its data. The other fifteen are seven animals: BUILD and MIRROR for bone_coyote, charcoal_outlaws, dust_devil, giant_scorpion, harpy_flock, satyr_band and vrykolakas, and FLOOR for charcoal_outlaws (a pot 257 mm in the ground). MIRROR names the middle parts off centre (27.3 voxels at the dust devil) and the scorpion's joints (1.08). Another runner has the same 16 on this commit.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wild_monsters | a7e889b9 | pass | 92 | 3.4 | 0 |
| test_creatures | a7e889b9 | **FAIL** rc=16 | 285 | 3.3 | 0 |
| test_beast_warns | a7e889b9 | pass | 46 | 3.3 | 0 |
| test_every_script_loads | a7e889b9 | pass | 149 | 3.3 | 0 |

**test_creatures** @ a7e889b9 (rc=16, 285 s)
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
  [FAIL] BAKED :: every creature is baked from its present data - 168 baked, stale ["black_dog", "blight_hound", "boar", "bone_coyote", "boss_obsidian_warden", "boss_pillar_troll", "boss_roost_dragon", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "charcoal_outlaws", "cow", "deer", "dire_boar", "dog", "dust_devil", "fox", "giant_scorpion", "goat", "harpy_flock", "hyena_spirit", "jaguar", "kelpie", "lion", "lynx", "lynx_young", "mammoth", "mammoth_revenant", "mammoth_young", "marsh_kelpie", "moor_hound", "otter", "pig", "satyr_band", "sheep", "stag", "vrykolakas", "were
SUMMARY 1500/1516
```
