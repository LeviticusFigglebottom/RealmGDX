# Result 1225_013010_worldgen_gt6 (complete, by GT6)
- branch: claude/pc-country-on @ f3bd0f7e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6, 25 December 01:33 UTC. First, unasked, f3bd0f7e with REALM_REGION=0: **the plants are not the switch's doing**, the same e49e11a9e773e9be/11126 and 958a15b216946b3b/6196 as with the country on. So a commit moved them. 800d2654b, 980789b18, ec723966e and 6f49b6927 follow.

## Which commit moved the two trees
| commit | what it is | flora | live |
|---|---|---|---|
| 48dea1b8 | the country's line before the join | ba7fc91e1d7def84/11126 | 707b5885e203055b/6198 |
| **b3ca605a** | **the join of batch 2 (b9bcc4de7)** | **e49e11a9e773e9be/11126** | **958a15b216946b3b/6196** |
| 6f49b692, 800d2654, 980789b1, ec723966, f3bd0f7e (country on and off) | after it | e49e... | 958a.../6196 |

`git status` of game and data showed no changed file before any run. So it came in with batch 2 of next6. The country plays no part: the digest builds its world with `region: false`.

**Tried and ruled out:** the new rule that leaves out crowns hanging into a clearing (`_clear_places`, 234a3370f). With only that switched off on b3ca605a the numbers stay e49e... and 958a...

## The cause, tried: commit 234a3370f, "a way does not begin behind a landmark", and it was meant
- Of the 15 clearings of Belorgard's wild places one alone differs between 48dea1b8 and b3ca605a: the way to `alder_boar_wallow` (-140, 100) begins at (-150.6, 42.0) instead of (-153.7, 42.7), since something built stood across the old one. The lane that is kept free of trees moved with it, and two trees fewer stand in the live world.
- **The trial:** on b3ca605a with only `ValleySight.built_across` switched off (it returns false), both digests are the test's own again, ba7fc91e1d7def84/11126 and 707b5885e203055b/6198, and row A is green.

**So the pins may be renewed with that reason:** `BEL_DIGEST` e49e11a9e773e9be/11126, `LIVE_DIGEST` 958a15b216946b3b/6196 (test_biome_flora.gd:26 and 34). It has nothing to do with the switch, nor with the shipped caches.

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
