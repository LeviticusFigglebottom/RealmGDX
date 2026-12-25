# Result 1225_011609_switch-bake_gt3 (part, 4 to come, 01:24 UTC, by GT3)
- branch: claude/pc-country-on @ f3bd0f7e9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**A, f3bd0f7e9: RED. One file of twenty is stale: the terrain.** Word for word:
```
BAKE: 20 files ({ "craft": 17, "dungeon": 1, "field": 1, "terrain": 1 }), 16412565 bytes, 125.9 s
shipped_cache_check: 20 files, 16398562 bytes shipped
shipped_cache_check: STALE -- rebake with tools/ci/shipped_cache_check.sh --write
  terrain_c2a361a87bab899d4d1e163f.bin differs
```
The field, the 17 craft files and the dungeon are byte for byte what a fresh build makes (on Linux here, so the machine does not matter for them). The new terrain file has the same name (same key) and is 14,003 bytes longer: whoever starts with the shipped files gets the old mesh, and the game does not notice. Likely cause: **the switch itself.** core/shipped_cache.gd says of these files (line 25): "the region is off in the default New Journey the caches are baked for: if it is ever on there, take its folder out and rebake", and ec723966e baked them before RegionSwitch turned the country on; the bake builds the valley with whatever RegionSwitch says. The file's name does not hold whether the country is on, so a journey with and one without ask for the same file. The other thing new since the bake, look-ground2 21dcf4ec6, touches a shader and how houses are dressed, no terrain. Two runs decide it: A3, the same check on f3bd0f7e9 with REALM_REGION=0, and A2, the check on 4d04747b0 (switch on, without look-ground2).

B, C and D follow.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| A_shipped_cache_check.f3bd0f7e | **red** | 167 | 3.8 | 3 |

A_shipped_cache_check.f3bd0f7e:
```
== A f3bd0f7e shipped_cache_check
f3bd0f7e92c9b66f654d69ddc235e23153c4e0d6
BAKE: 20 files ({ "craft": 17, "dungeon": 1, "field": 1, "terrain": 1 }), 16412565 bytes, 125.9 s -> /home/user/w/xdg.8b0nhufc/shipped_cache.rKd2pK/out
shipped_cache_check: 20 files, 16398562 bytes shipped
shipped_cache_check: STALE -- rebake with tools/ci/shipped_cache_check.sh --write
  terrain_c2a361a87bab899d4d1e163f.bin differs
```
