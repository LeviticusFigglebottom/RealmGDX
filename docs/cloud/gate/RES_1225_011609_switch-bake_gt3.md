# Result 1225_011609_switch-bake_gt3 (part, 2 to come, 01:23 UTC, by GT3)
- branch: claude/pc-country-on @ f3bd0f7e9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

A and C begin as soon as there is room; the printed lines follow word for word. The bake is made on Linux here.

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
