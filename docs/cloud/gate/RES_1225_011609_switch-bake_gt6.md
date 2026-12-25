# Result 1225_011609_switch-bake_gt6 (part, 1 to come, by GT6)
- branch: claude/pc-country-on @ f3bd0f7e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6 whole, 25 December 01:18 UTC, before everything else on this box: A and B on f3bd0f7e, then C and D on 85cb80fd, one after the other, each run in a fresh user folder. E follows only after these.

**Row A is in (01:21 UTC): STALE, by one file.** 19 of 20 files are byte for byte what a fresh build makes, the voxel field among them; `terrain_c2a361a87bab899d4d1e163f.bin` differs. Word for word:
```
BAKE: 20 files ({ "craft": 17, "dungeon": 1, "field": 1, "terrain": 1 }), 16412565 bytes, 79.4 s -> /tmp/shipped_cache.Bn2jAe/out
shipped_cache_check: 20 files, 16398562 bytes shipped
shipped_cache_check: STALE -- rebake with tools/ci/shipped_cache_check.sh --write
  terrain_c2a361a87bab899d4d1e163f.bin differs
exit 1
```

**Row B is in (01:24 UTC): shipped and fresh are the same.** Word for word:
```
B1, as it is:
     Belorgard flora digest e49e11a9e773e9be/11126 (10197 ms)
FAIL A Belorgard's flora scatter and shared variants unchanged (e49e11a9e773e9be/11126, expected ba7fc91e1d7def84/11126)
     Belorgard live digest 958a15b216946b3b/6196
B2, REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1:
     Belorgard flora digest e49e11a9e773e9be/11126 (49831 ms)
FAIL A Belorgard's flora scatter and shared variants unchanged (e49e11a9e773e9be/11126, expected ba7fc91e1d7def84/11126)
     Belorgard live digest 958a15b216946b3b/6196
```
So the shipped ground gives the same plants as a fresh one, both digests. The FAIL is the same in both runs: it is the number written into the test (`BEL_DIGEST` ba7fc91e..., `LIVE_DIGEST` 707b5885.../6198 at test_biome_flora.gd:26 and 34) that no longer fits this tree, not the cache.

**WHY THE TERRAIN DIFFERS (01:29 UTC): THE SWITCH, nothing else.** Three bakes on f3bd0f7e, one box:

| terrain_c2a361a87bab899d4d1e163f.bin | bytes | sha256 |
|---|---|---|
| shipped | 10115928 | 404c2537425268be |
| fresh, as it is (country on) | 10129931 | 03ac8a3057a47750 |
| fresh, REALM_REGION=0 | 10115928 | **404c2537425268be, the shipped one** |

So it is neither chance nor PC against Linux: the shipped file was baked while the country was off, and with it on the home valley's terrain meshes come out otherwise. The field is the same in all three (dee75c3dfa94fb7c). The digests say the same: 85cb80fd, where the country is off by default, gives the test's own numbers (ba7fc91e1d7def84/11126, 707b5885e203055b/6198); f3bd0f7e with it on gives e49e11a9.../958a15b2.
**What follows:** bake once more with the switch ON (`shipped_cache_check.sh --write` on the final sha) and set the two pins of test_biome_flora anew. Mind that a journey with the country off then asks for the other mesh: both have the same file name, so the name does not tell the two apart. Whether the game notices, or a journey of the one kind is given the other's mesh, is to be looked at (by the name alone, not tried).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| shipped_cache_check (rows_A_and_B) | f3bd0f7e | **FAIL** rc=1 | 299 | 4.0 | 0 |
| bake_shipped_cache (why_the_terrain_differs) | f3bd0f7e | pass | 247 | 4.1 | 0 |

**shipped_cache_check (rows_A_and_B)** @ f3bd0f7e (rc=1, 299 s)
```
ROW B1 as it is | FAIL A Belorgard's flora scatter and shared variants unchanged (e49e11a9e773e9be/11126, expected ba7fc91e1d7def84/11126)
ROW B2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 | FAIL A Belorgard's flora scatter and shared variants unchanged (e49e11a9e773e9be/11126, expected ba7fc91e1d7def84/11126)
```

shipped_cache_check (rows_A_and_B) @ f3bd0f7e, lines asked for:
```
ROW A | f3bd0f7e92c9b66f654d69ddc235e23153c4e0d6 01:19:13, files of game/shipped_cache changed against the commit: 0
ROW A | BAKE: 20 files ({ "craft": 17, "dungeon": 1, "field": 1, "terrain": 1 }), 16412565 bytes, 79.4 s -> /tmp/shipped_cache.Bn2jAe/out
ROW A | shipped_cache_check: 20 files, 16398562 bytes shipped
ROW A | shipped_cache_check: STALE -- rebake with tools/ci/shipped_cache_check.sh --write
ROW A |   terrain_c2a361a87bab899d4d1e163f.bin differs
ROW A | exit 1
ROW B1 as it is | Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
ROW B1 as it is |      Belorgard flora digest e49e11a9e773e9be/11126 (10197 ms)
ROW B1 as it is | FAIL A Belorgard's flora scatter and shared variants unchanged (e49e11a9e773e9be/11126, expected ba7fc91e1d7def84/11126)
ROW B1 as it is |      Belorgard live digest 958a15b216946b3b/6196
ROW B1 as it is | exit 0
ROW B2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 | Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
ROW B2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 |      Belorgard flora digest e49e11a9e773e9be/11126 (49831 ms)
ROW B2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 | FAIL A Belorgard's flora scatter and shared variants unchanged (e49e11a9e773e9be/11126, expected ba7fc91e1d7def84/11126)
ROW B2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 |      Belorgard live digest 958a15b216946b3b/6196
ROW B2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 | exit 0
ROW B | done 01:24:12
```

bake_shipped_cache (why_the_terrain_differs) @ f3bd0f7e, lines asked for:
```
ROW shipped | f3bd0f7e terrain_c2a361a87bab899d4d1e163f.bin 10115928 bytes 404c2537425268be
ROW again | BAKE: 20 files ({ "craft": 17, "dungeon": 1, "field": 1, "terrain": 1 }), 16412565 bytes, 85.0 s -> ~/gt6/state/xdg_why.WYiQ2z/o
ROW again | terrain_c2a361a87bab899d4d1e163f.bin 10129931 bytes 03ac8a3057a47750
ROW again | field_d227072a6325861478c04acd.bin 3457068 bytes dee75c3dfa94fb7c
ROW REALM_REGION=0 | BAKE: 20 files ({ "craft": 17, "dungeon": 1, "field": 1, "terrain": 1 }), 16398562 bytes, 81.5 s -> ~/gt6/state/xdg_why.WYiQ2z/o
ROW REALM_REGION=0 | terrain_c2a361a87bab899d4d1e163f.bin 10115928 bytes 404c2537425268be
ROW REALM_REGION=0 | field_d227072a6325861478c04acd.bin 3457068 bytes dee75c3dfa94fb7c
```
