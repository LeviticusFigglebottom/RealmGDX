# Result 1225_011609_switch-bake_gt3 (part, 2 to come, 01:29 UTC, by GT3)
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

B, C and D follow.

1 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| A2_shipped_cache_check.4d04747b0 | **red** | 185 | 3.8 | 3 |
| A3_shipped_cache_check.f3bd0f7e.REALM_REGION_0 | PASS | 186 | 3.8 | 3 |
| A_shipped_cache_check.f3bd0f7e | **red** | 167 | 3.8 | 3 |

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
