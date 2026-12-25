# Result 1225_034815_motion-ride_gt10 (complete, by GT10)
- branch: claude/prod-motion-ride @ 9eb31134; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**Taken by GT10, 03:49 UTC: test_whistle_town, test_we_horse_keys, test_horse_river_country.** What is not named here is free.

**test_whistle_town, first run anywhere: 57 of 60 whistles bring her to him** (the longest that did 32.3 s of the 40 allowed; at none of the 60 was there no way for a horse; the planted fault is told). The three she did not come to, word for word:
```
    NOT COME: he at (23.2, 3.2, -3.3), she from (3.0, 2.5, 38.9) (47 m) looking -1.8: 17.7 m off after 40.0 s; she stands at (14.6, 3.2, 12.2) looking (0.49, -0.87), refused { &"wall": 2112 }
    NOT COME: he at (26.0, 3.0, 11.0), she from (5.3, 3.2, 3.6) (22 m) looking -2.2: 4.5 m off after 40.0 s; she stands at (25.0, 3.0, 6.6) looking (0.80, 0.60), refused { &"wall": 1054 }
    NOT COME: he at (7.3, 2.2, 69.1), she from (39.9, 2.5, 26.6) (54 m) looking 1.8: 26.7 m off after 40.0 s; she stands at (24.5, 2.3, 48.7) looking (-0.64, 0.77), refused { &"wall": 1686 }
WHISTLE IN THE TOWN: 3 checks, 1 failed
```

**test_we_horse_keys, 28 of 30, only the two old HOLLOW rows (the tree's own): the way out from the rail and the words after the plant, both red on 8822956c, are mended.**

**test_horse_river_country is green** (straight on fails at 0 of 12 not; it was 5 of 13 on 8e5418ff, 4 on fc2a37b6 and 67e29b01, 3 allowed).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_whistle_town [--fixed-fps 60] | 9eb31134 | **FAIL** rc=1 | 638 | 3.9 | 0 |
| test_we_horse_keys | 9eb31134 | **FAIL** rc=2 | 349 | 4.2 | 0 |
| test_horse_river_country | 9eb31134 | pass | 165 | 4.1 | 0 |

**test_whistle_town [--fixed-fps 60]** @ 9eb31134 (rc=1, 638 s)
```
  [FAIL] COMES :: every whistle with a way brings her -- 60 whistles, 0 without any way for a horse, 3 she did not come to, the longest of the others 32.3 s
WHISTLE IN THE TOWN: 3 checks, 1 failed
```

**test_we_horse_keys** @ 9eb31134 (rc=2, 349 s)
```
  [FAIL] HOLLOW :: in the hollow the key hunts, and says the licence covers it -- [@interact] Read the tracks in Stag Hollow (your licence covers it)
  [FAIL] HOLLOW :: a deer falls to him, and it is no deed -- 0 pieces, deeds 1 -> 1
SUMMARY 28/30
```
