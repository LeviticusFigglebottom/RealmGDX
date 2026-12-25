# Result 1224_230524_dungeons-db-bodies6_gt9 (complete, by GT9)
- branch: claude/cloud-db-bodies6 @ 3a1efe52; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**Taken again by GT9, 04:33 UTC, what was left: test_foes_come, test_delve_e2e, test_db_posts_e2e, test_site_presets, test_region_far, test_region_sweep, test_ways_ridden (sets 0 and 3).**

**test_foes_come, 14 of 16:** FC2, six of seven foes noticed him and struck, barrow_goblin_tribe_7 came too late; FC6, the ghoul site_0/L0R03/ghoul#0 did not stand in the shut door's place within 10 s. On 1ea49abc it was green twice (GT8, GT9). **Green on the second run here (row "again"), so this is chance or load, no verdict against the branch.**

**test_region_sweep, one row red, known and cured elsewhere:** kept town furniture 6.2 MB of 5 allowed. The branch has the dressed plots and not yet 85cb80fd, which bounds them (3.0 MB there); the next merge of the country mends it. Not DB's.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_foes_come | 3a1efe52 | **FAIL** rc=1 | 516 | 4.3 | 0 |
| test_delve_e2e | 3a1efe52 | pass | 331 | 5.5 | 0 |
| test_db_posts_e2e | 3a1efe52 | pass | 291 | 4.4 | 0 |
| test_site_presets | 3a1efe52 | pass | 315 | 4.1 | 0 |
| test_region_far | 3a1efe52 | pass | 335 | 5.4 | 0 |
| test_region_sweep | 3a1efe52 | **FAIL** rc=1 | 730 | 4.0 | 0 |
| test_ways_ridden -- set=0 | 3a1efe52 | pass | 425 | 4.6 | 0 |
| test_ways_ridden -- set=3 | 3a1efe52 | pass | 331 | 4.4 | 0 |
| test_foes_come (again) | 3a1efe52 | pass | 489 | 4.2 | 0 |

**test_foes_come** @ 3a1efe52 (rc=1, 516 s)
```
  [FAIL] [FC2] slot 0: he walked 52 m by the key; 6 of 7 foes noticed him and struck, median 5.3 s, slowest 6.4 s after it; late ["barrow_goblin_tribe_7"]
  [FAIL] [FC6] slot 1: site_0/L0R03/ghoul#0 never stands in the shut door's place in 10 s (struck by another way), and comes when it is open, after 11.7 s
SUMMARY: 14/16 PASS, 2 FAIL
```

**test_region_sweep** @ 3a1efe52 (rc=1, 730 s)
```
FAIL what is made once and kept stays within its bounds, MB: houses 0.3, houses' solid shapes 3.2, plants' boxes 4.8, set pieces of the woods 0.1, town furniture 6.2; over: town furniture 6.2 of 5
REGION SWEEP: 1 FAILED
```
