# Result 1225_061500_words-join9_gt9 (complete, by GT9)
- branch: claude/cloud-t-join @ 1270ef55; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 6

1 name(s) not on the branch, not run.

**Taken by GT9, 06:16 UTC: test_life_companions, test_w_manor_dues_live, test_w_lord_live, test_ws7_road_encounters, test_wild_places_journey, test_rumours_journey.** What is not named here is free.

test_ws7_road_encounters is no name of this tree; test_road_encounters_integrated runs for it.

**test_road_encounters_integrated, 26 of 27, G2.1: a count that has grown.** The row asks for 37 of 37 kinds of land; the tree has 40 now (olive terraces, laurel forest and cactus scrub came in), so 40/37 is red. Mend the number, or let the test count the lands itself; no fault in valley_road_encounters by this suite.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_life_companions | 1270ef55 | pass | 331 | 4.5 | 0 |
| test_w_manor_dues_live | 1270ef55 | pass | 618 | 4.6 | 0 |
| test_w_lord_live | 1270ef55 | pass | 309 | 4.7 | 0 |
| test_ws7_road_encounters | 1270ef55 | **NOT RUN** | 0 |  | 0 |
| test_wild_places_journey | 1270ef55 | pass | 337 | 4.6 | 0 |
| test_rumours_journey | 1270ef55 | pass | 257 | 4.7 | 0 |
| test_road_encounters_integrated | 1270ef55 | **FAIL** rc=1 | 56 | 3.1 | 0 |

**test_ws7_road_encounters** @ 1270ef55 (rc=-2, 0 s)
```
no such suite on this commit
```

**test_road_encounters_integrated** @ 1270ef55 (rc=1, 56 s)
```
  [FAIL] G2.1: Live C++ Chronicle indexed road corridors & all 37/37 canonical biomes covered (sum=10000 bp each) — realms=3 setls=23 corridors=41 biomes=40/37
=== ROAD ENCOUNTERS GATE SUMMARY: 26 passed, 1 failed (16229 ms) -> FAIL ===
```
