# Result 1225_011609_switch-bake_gt6 (complete, by GT6)
- branch: claude/pc-country-on @ f3bd0f7e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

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

So it is neither chance nor PC against Linux: the shipped file was baked while the country was off, and with it on the home valley's terrain meshes come out otherwise. The field is the same in all three (dee75c3dfa94fb7c). **The plants' digests are another matter (corrected 01:36 UTC):** I had put them down to the switch as well. They are not: f3bd0f7e with REALM_REGION=0 gives the same e49e11a9e773e9be/11126 and 958a15b216946b3b/6196 as with the country on, while 85cb80fd gives the test's own numbers. So a commit between the two moved Belorgard's plants (1225_013010_worldgen asks which).
**What follows:** bake once more with the switch ON (`shipped_cache_check.sh --write` on the final sha). The two pins of test_biome_flora are a matter of their own and explained by now: 234a3370f moved them on purpose, see 1225_013010_worldgen_gt6; they may be renewed. Mind that a journey with the country off then asks for the other mesh: both have the same file name, so the name does not tell the two apart. Whether the game notices, or a journey of the one kind is given the other's mesh, is to be looked at (by the name alone, not tried).

**Rows C and D are in (01:31 UTC), 85cb80fd.** C is STALE as you expected (15 files of 23 December). Its fresh bake has 16398562 bytes, exactly what is shipped on f3bd0f7e. D, word for word:
```
ROW D1 as it is |      Belorgard flora digest ba7fc91e1d7def84/11126 (67521 ms)
ROW D1 as it is | ok   A Belorgard's flora scatter and shared variants unchanged (ba7fc91e1d7def84/11126, expected ba7fc91e1d7def84/11126)
ROW D1 as it is |      Belorgard live digest 707b5885e203055b/6198
ROW D1 as it is | exit 0
ROW D2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 |      Belorgard flora digest ba7fc91e1d7def84/11126 (60446 ms)
ROW D2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 | ok   A Belorgard's flora scatter and shared variants unchanged (ba7fc91e1d7def84/11126, expected ba7fc91e1d7def84/11126)
ROW D2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 |      Belorgard live digest 707b5885e203055b/6198
ROW D2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 | exit 0
```
**Can the game tell the two terrain files apart? By the code, no.** `voxel_overworld.gd`: the shipped one is found by the field's `ship_identity`, the user's one by `terrain_cache_path()`, which hashes the engine's version, the field's source key and the mesher's script. The country is in neither, and the field is the same with it on or off. So whichever mesh is shipped is given to both kinds of journey, and in the user folder the first journey's mesh is taken by the next. Read, not tried. The cure that fits: put the switch (or `TRVL.country_rev`) into both keys and ship both meshes, or make the mesh the same.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| shipped_cache_check (rows_A_and_B) | f3bd0f7e | **FAIL** rc=1 | 299 | 4.0 | 0 |
| shipped_cache_check (rows_C_and_D) | 85cb80fd | **FAIL** rc=1 | 383 | 3.9 | 0 |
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

**shipped_cache_check (rows_C_and_D)** @ 85cb80fd (rc=1, 383 s)
```
... last lines:
ROW C | exit 1
ROW D1 as it is | Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
ROW D1 as it is |      Belorgard flora digest ba7fc91e1d7def84/11126 (67521 ms)
ROW D1 as it is | ok   A Belorgard's flora scatter and shared variants unchanged (ba7fc91e1d7def84/11126, expected ba7fc91e1d7def84/11126)
ROW D1 as it is |      Belorgard live digest 707b5885e203055b/6198
ROW D1 as it is | exit 0
ROW D2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 | Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
ROW D2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 |      Belorgard flora digest ba7fc91e1d7def84/11126 (60446 ms)
ROW D2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 | ok   A Belorgard's flora scatter and shared variants unchanged (ba7fc91e1d7def84/11126, expected ba7fc91e1d7def84/11126)
ROW D2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 |      Belorgard live digest 707b5885e203055b/6198
ROW D2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 | exit 0
ROW D | done 01:31:34
```

shipped_cache_check (rows_C_and_D) @ 85cb80fd, lines asked for:
```
ROW C | 85cb80fd43ec3bf476d43b9a8d7a4aba601814ce 01:25:13, files of game/shipped_cache changed against the commit: 0
ROW C | BAKE: 20 files ({ "craft": 17, "dungeon": 1, "field": 1, "terrain": 1 }), 16398562 bytes, 78.3 s -> /tmp/shipped_cache.LvapWC/out
ROW C | shipped_cache_check: 15 files, 16033539 bytes shipped
ROW C | shipped_cache_check: STALE -- rebake with tools/ci/shipped_cache_check.sh --write
ROW C |   craft_05ac053ec6fc41710592e9ba.bin made but not shipped
ROW C |   craft_0a63d63dfc162d8511fbf916.bin shipped but no longer made
ROW C |   craft_111cf977e574a31020109621.bin made but not shipped
ROW C |   craft_17ac4f73ae2ac93adb927fe4.bin made but not shipped
ROW C |   craft_34a303a43c17f23732620a38.bin made but not shipped
ROW C |   craft_364781c4b26373ed92e6ae6c.bin shipped but no longer made
ROW C |   craft_3e61577dabc71f74017d5186.bin made but not shipped
ROW C |   craft_4019ad6d238f8718d6d4ab95.bin made but not shipped
ROW C |   craft_414a846fa0528521ee4274af.bin made but not shipped
ROW C |   craft_424769536997ca59c3c7b566.bin made but not shipped
ROW C |   craft_42f9bdace68bfc33ead31678.bin made but not shipped
ROW C |   craft_566856d0b64d1d2777d89829.bin shipped but no longer made
ROW C |   craft_885a13776e4913e188b11788.bin shipped but no longer made
ROW C |   craft_9440a42aaba6a6bb792638b9.bin shipped but no longer made
ROW C |   craft_9a893cc8314cda3cfa54fa34.bin shipped but no longer made
ROW C |   craft_ad090b747f5a9621b8564de5.bin shipped but no longer made
ROW C |   craft_b9bc515b0b16ba18bfcb69d1.bin shipped but no longer made
ROW C |   craft_bec374a3b9570c63b933019c.bin made but not shipped
ROW C |   craft_bed34da7841af5813da2cafa.bin made but not shipped
ROW C |   craft_d09ce776c5a3f1ba8a06c086.bin made but not shipped
ROW C |   craft_e31caf471324665189bc4f9c.bin shipped but no longer made
ROW C |   craft_e994858ffcae9f043efa0581.bin shipped but no longer made
ROW C |   craft_ea5a63febf488bd1aedabd69.bin shipped but no longer made
ROW C |   craft_eb5ea6a32d7d5a95c2e4a152.bin made but not shipped
ROW C |   craft_f2be01ad31215bc3d7851931.bin shipped but no longer made
ROW C |   craft_f44231c4435c783ae749fc29.bin made but not shipped
ROW C |   craft_f6a694c6e14538e5530844ae.bin made but not shipped
ROW C |   craft_f6c7d84535b0dc30459c24fd.bin made but not shipped
ROW C |   craft_feeef5afe676db421f7cfdc7.bin made but not shipped
ROW C |   dungeon_152559f9542b98b6d2abfa35.bin shipped but no longer made
ROW C | exit 1
ROW D1 as it is | Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
ROW D1 as it is |      Belorgard flora digest ba7fc91e1d7def84/11126 (67521 ms)
ROW D1 as it is | ok   A Belorgard's flora scatter and shared variants unchanged (ba7fc91e1d7def84/11126, expected ba7fc91e1d7def84/11126)
ROW D1 as it is |      Belorgard live digest 707b5885e203055b/6198
ROW D1 as it is | exit 0
ROW D2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 | Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
ROW D2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 |      Belorgard flora digest ba7fc91e1d7def84/11126 (60446 ms)
ROW D2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 | ok   A Belorgard's flora scatter and shared variants unchanged (ba7fc91e1d7def84/11126, expected ba7fc91e1d7def84/11126)
ROW D2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 |      Belorgard live digest 707b5885e203055b/6198
ROW D2 REALM_NO_SHIPPED_CACHE=1 REALM_NO_FIELD_CACHE=1 | exit 0
ROW D | done 01:31:34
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
