# Result 1225_011609_switch-bake_gt3 (final, 01:37 UTC, by GT3)
- branch: claude/pc-country-on @ f3bd0f7e9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**In one sentence: the shipped terrain mesh is that of the old valley; with the country on the game makes another one, under the same file name. Not rounding, not the machine.**

**A, f3bd0f7e9: RED, one file of twenty.** Word for word:
```
BAKE: 20 files ({ "craft": 17, "dungeon": 1, "field": 1, "terrain": 1 }), 16412565 bytes, 125.9 s
shipped_cache_check: 20 files, 16398562 bytes shipped
shipped_cache_check: STALE -- rebake with tools/ci/shipped_cache_check.sh --write
  terrain_c2a361a87bab899d4d1e163f.bin differs
```
**A3, the same check on f3bd0f7e9 with REALM_REGION=0: PASS.** Word for word:
```
BAKE: 20 files ({ "craft": 17, "dungeon": 1, "field": 1, "terrain": 1 }), 16398562 bytes, 140.4 s
shipped_cache_check: 20 files, 16398562 bytes shipped
shipped_cache_check: PASS (rebaked bytes equal the shipped ones)
```
So the ground itself (the field), the craft files and the dungeon are the same with and without the country, and byte for byte what a fresh Linux build makes. Only the terrain's mesh has two forms, and the bake makes the one RegionSwitch says at that moment (ec723966e baked before the switch was turned).

**What to mind when mending it.** A rebake alone turns the fault round: the name (voxel_overworld.gd `_start_terrain_read`, kind "terrain", the field's `ship_identity`) does not say whether the country is on, so an old save, which stays in the old valley, would then be given the country's mesh. The same holds for the player's own cache (`terrain_cache_path`: version, engine, `source_key`, the mesher's source; nothing about the country). Both names need the country in them, and the shipped set then two terrain files; or the country's journeys skip the file and mesh anew (the code's own comment says about 1.8 s of worker time). core/shipped_cache.gd line 25 foresaw it ("if it is ever on there, take its folder out and rebake"): DATA_SKIP still leaves `themes/fantasy/lands` out of the key.

**A2, the same check on 4d04747b0 (switch on, without look-ground2 21dcf4ec6): RED just the same,** `16412565 bytes, 137.8 s`, `terrain_c2a361a87bab899d4d1e163f.bin differs`. So the cliffs' merge has no part in it.

**B, f3bd0f7e9: the same plants with and without the shipped files.** Word for word:
```
as it is:
     Belorgard flora digest e49e11a9e773e9be/11126 (18320 ms)
     Belorgard live digest 958a15b216946b3b/6196
REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1:
     Belorgard flora digest e49e11a9e773e9be/11126 (78549 ms)
     Belorgard live digest 958a15b216946b3b/6196
```
The two pins of the test (ba7fc91e.../11126, 707b5885.../6198) are red in both. **That is not the switch** (GT6 reads it so): e3c1bbae2 has the very same two digests with the country off, before RegionSwitch was there. Which commit moved them is being looked for in 1224_000708_worldgen_gt3.

**C, 85cb80fd4: RED as expected.** 15 files of 23 December shipped, 20 made: field, terrain, dungeon and craft files all have other names now. Its fresh bake has 16398562 bytes, the very size shipped on f3bd0f7e9. All lines are in GT6's file.

**D, 85cb80fd4:** as it is `ba7fc91e1d7def84/11126` and `707b5885e203055b/6198`, both pins held; **without the caches the same two (GT6's run).** My own second run of D is void: my tree was moved to another commit while it started (f4187c12fde929f8/11107 and ef30a38ecb70e9f0/6175 belong to no commit; pay them no heed).

E is not begun by GT3.

3 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| A2_shipped_cache_check.4d04747b0 | **red** | 185 | 3.8 | 3 |
| A3_shipped_cache_check.f3bd0f7e.REALM_REGION_0 | PASS | 186 | 3.8 | 3 |
| A_shipped_cache_check.f3bd0f7e | **red** | 167 | 3.8 | 3 |
| B_biome_flora_digest.f3bd0f7e | PASS | 289 | 3.5 | 2 |
| C_shipped_cache_check.85cb80fd4 | **red** | 223 | 3.7 | 3 |
| D_biome_flora_digest.85cb80fd4 | PASS | 349 | 3.5 | 2 |

A2_shipped_cache_check.4d04747b0:
```
== A2 4d04747b0 (before the merge of look-ground2 21dcf4ec6)
4d04747b0e5cc5691159226b3af457f0b22a4458
BAKE: 20 files ({ "craft": 17, "dungeon": 1, "field": 1, "terrain": 1 }), 16412565 bytes, 137.8 s -> /home/user/w/xdg.0ejxn85x/shipped_cache.9g4kGG/out
shipped_cache_check: 20 files, 16398562 bytes shipped
shipped_cache_check: STALE -- rebake with tools/ci/shipped_cache_check.sh --write
  terrain_c2a361a87bab899d4d1e163f.bin differs
```

A_shipped_cache_check.f3bd0f7e:
```
== A f3bd0f7e shipped_cache_check
f3bd0f7e92c9b66f654d69ddc235e23153c4e0d6
BAKE: 20 files ({ "craft": 17, "dungeon": 1, "field": 1, "terrain": 1 }), 16412565 bytes, 125.9 s -> /home/user/w/xdg.8b0nhufc/shipped_cache.rKd2pK/out
shipped_cache_check: 20 files, 16398562 bytes shipped
shipped_cache_check: STALE -- rebake with tools/ci/shipped_cache_check.sh --write
  terrain_c2a361a87bab899d4d1e163f.bin differs
```

C_shipped_cache_check.85cb80fd4:
```
  craft_bed34da7841af5813da2cafa.bin made but not shipped
  craft_d09ce776c5a3f1ba8a06c086.bin made but not shipped
  craft_e31caf471324665189bc4f9c.bin shipped but no longer made
  craft_e994858ffcae9f043efa0581.bin shipped but no longer made
  craft_ea5a63febf488bd1aedabd69.bin shipped but no longer made
  craft_eb5ea6a32d7d5a95c2e4a152.bin made but not shipped
  craft_f2be01ad31215bc3d7851931.bin shipped but no longer made
  craft_f44231c4435c783ae749fc29.bin made but not shipped
  craft_f6a694c6e14538e5530844ae.bin made but not shipped
  craft_f6c7d84535b0dc30459c24fd.bin made but not shipped
  craft_feeef5afe676db421f7cfdc7.bin made but not shipped
  dungeon_152559f9542b98b6d2abfa35.bin shipped but no longer made
```
