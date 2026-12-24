# Result 1224_232142_worldgen_gt9 (part, 2 to come, by GT9)
- branch: claude/prod-worldgen-places @ e836d2c9; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 23:24 UTC: test_region_pages, test_region_far, test_biome_flora, test_wild_country_data.** (1224_232314 is the same list on the same sha.) What is not named here is free.

**test_biome_flora, two pins red (A):** Belorgard's scatter is e49e11a9e773e9be/11126 (ba7fc91e1d7def84/11126 expected) and the woods planted are 958a15b216946b3b/6196 (707b5885e203055b/6198): two plants fewer and some of another kind or place. The number of the scatter is the same. If the places' ground was meant to move Belorgard, the pins want renewing; if not, something reaches the home page that should not. All of F is green. Not run on the parents.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_biome_flora | e836d2c9 | **FAIL** rc=1 | 521 | 3.6 | 0 |
| test_wild_country_data | e836d2c9 | pass | 169 | 2.7 | 0 |

**test_biome_flora** @ e836d2c9 (rc=1, 521 s)
```
FAIL A Belorgard's flora scatter and shared variants unchanged (e49e11a9e773e9be/11126, expected ba7fc91e1d7def84/11126)
FAIL A the woods the game plants in Belorgard unchanged (958a15b216946b3b/6196, expected 707b5885e203055b/6198)
FAILS 2
```
