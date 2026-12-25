# Result 1225_013010_worldgen_gt6 (complete, by GT6)
- branch: claude/pc-country-on @ f3bd0f7e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6, 25 December 01:33 UTC. First, unasked, f3bd0f7e with REALM_REGION=0: **the plants are not the switch's doing**, the same e49e11a9e773e9be/11126 and 958a15b216946b3b/6196 as with the country on. So a commit moved them. 800d2654b, 980789b18, ec723966e and 6f49b6927 follow.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_biome_flora (digest_only_country_off) | f3bd0f7e | pass | 54 | 3.7 | 0 |
| test_biome_flora (digest_only_800d2654) | 800d2654 | pass | 101 | 3.7 | 0 |
| test_biome_flora (digest_only_980789b1) | 980789b1 | pass | 111 | 3.7 | 0 |
| test_biome_flora (digest_only_ec723966) | ec723966 | pass | 64 | 3.6 | 0 |
| test_biome_flora (digest_only_6f49b692) | 6f49b692 | pass | 107 | 3.7 | 0 |
| test_biome_flora (digest_only_48dea1b8) | 48dea1b8 | pass | 92 | 3.6 | 0 |
| test_biome_flora (digest_only_b3ca605a) | b3ca605a | pass | 90 | 3.6 | 0 |

test_biome_flora (digest_only_country_off) @ f3bd0f7e, lines asked for:
```
     Belorgard flora digest e49e11a9e773e9be/11126 (7836 ms)
FAIL A Belorgard's flora scatter and shared variants unchanged (e49e11a9e773e9be/11126, expected ba7fc91e1d7def84/11126)
     Belorgard live digest 958a15b216946b3b/6196
```

test_biome_flora (digest_only_800d2654) @ 800d2654, lines asked for:
```
STATUS of game and data against the commit: 0 changed files besides the generated .uid and .import
     Belorgard flora digest e49e11a9e773e9be/11126 (57157 ms)
FAIL A Belorgard's flora scatter and shared variants unchanged (e49e11a9e773e9be/11126, expected ba7fc91e1d7def84/11126)
     Belorgard live digest 958a15b216946b3b/6196
```

test_biome_flora (digest_only_980789b1) @ 980789b1, lines asked for:
```
STATUS of game and data against the commit: 0 changed files besides the generated .uid and .import
     Belorgard flora digest e49e11a9e773e9be/11126 (62605 ms)
FAIL A Belorgard's flora scatter and shared variants unchanged (e49e11a9e773e9be/11126, expected ba7fc91e1d7def84/11126)
     Belorgard live digest 958a15b216946b3b/6196
```

test_biome_flora (digest_only_ec723966) @ ec723966, lines asked for:
```
STATUS of game and data against the commit: 0 changed files besides the generated .uid and .import
     Belorgard flora digest e49e11a9e773e9be/11126 (12466 ms)
FAIL A Belorgard's flora scatter and shared variants unchanged (e49e11a9e773e9be/11126, expected ba7fc91e1d7def84/11126)
     Belorgard live digest 958a15b216946b3b/6196
```

test_biome_flora (digest_only_6f49b692) @ 6f49b692, lines asked for:
```
STATUS of game and data against the commit: 0 changed files besides the generated .uid and .import
     Belorgard flora digest e49e11a9e773e9be/11126 (57830 ms)
FAIL A Belorgard's flora scatter and shared variants unchanged (e49e11a9e773e9be/11126, expected ba7fc91e1d7def84/11126)
     Belorgard live digest 958a15b216946b3b/6196
```

test_biome_flora (digest_only_48dea1b8) @ 48dea1b8, lines asked for:
```
STATUS changed files of game and data: 0
     Belorgard flora digest ba7fc91e1d7def84/11126 (46786 ms)
     Belorgard live digest 707b5885e203055b/6198
```

test_biome_flora (digest_only_b3ca605a) @ b3ca605a, lines asked for:
```
STATUS changed files of game and data: 0
     Belorgard flora digest e49e11a9e773e9be/11126 (45821 ms)
FAIL A Belorgard's flora scatter and shared variants unchanged (e49e11a9e773e9be/11126, expected ba7fc91e1d7def84/11126)
     Belorgard live digest 958a15b216946b3b/6196
```
