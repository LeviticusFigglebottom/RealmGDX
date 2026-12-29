# Result 1229_214629_dungeons_r29_gt6 (complete, by GT6)
- branch: claude/prod-dungeons-r29 @ 3606a976; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **8 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 66; leak or orphan lines: 0

taken by GT6: suites test_last_procession, test_last_procession_live, test_site_presets, test_site_puzzles, test_db_senses, test_db_lord_event, test_db_bosses_unit, test_db_bosses_e2e, 21:47 UTC. **What is not named here is free.**

- **test_site_puzzles is red only on this branch** (25 of 27; green on 86ae5988 and fed5ee5c). S1: five haunted_manor plans of 1008 have no way by logic (seeds 21362, 37200, 45119 at t4; 5786, 45381 at t6). P1: a family uses a model the core rules do not know. And 43 SCRIPT ERROR lines: `SitePuzzleModels.goal`, site_puzzle_models.gd:249, asks a dictionary without it for `n` (called by puzzle_solver.gd:20 from site_puzzles.gd:335). Whether the error is the cause of S1 is not tried.
- **test_db_bosses_e2e BE5** (11 of 12): what the boss kept is told as "... the Black Physician falls. You take: blight ichor." and the row does not accept it. The suite is green on fed5ee5c (RES_1229_idle_gem-more_gt6), so it is new here, the words or the test's wish for them.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_last_procession | 3606a976 | pass | 62 | 3.9 | 0 |
| test_last_procession_live | 3606a976 | pass | 145 | 5.0 | 1 |
| test_site_presets | 3606a976 | pass | 301 | 4.5 | 0 |
| test_site_puzzles | 3606a976 | **FAIL** rc=1 | 253 | 3.4 | 43 |
| test_db_senses | 3606a976 | pass | 82 | 3.6 | 0 |
| test_db_lord_event | 3606a976 | pass | 201 | 4.0 | 0 |
| test_db_bosses_unit | 3606a976 | pass | 50 | 3.4 | 22 |
| test_db_bosses_e2e | 3606a976 | **FAIL** rc=1 | 237 | 5.3 | 0 |
| test_site_puzzles (old_build) | 86ae5988 | pass | 245 | 3.2 | 0 |
| test_site_puzzles (fed5) | fed5ee5c | pass | 265 | 3.3 | 0 |

**test_site_puzzles** @ 3606a976 (rc=1, 253 s)
```
  [FAIL] [P1] families use >= 12 distinct models, all known to the core rules -- ["pools", "train", "flip_ring", "balance", "beam", "tones", "lineage", "seal", "lock", "plates", "rings", "levers", "pipes", "push"]
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
```

**test_db_bosses_e2e** @ 3606a976 (rc=1, 237 s)
```
  [FAIL] BE5 what he kept is told on the screen: "Physician Maud Harrow the Black Physician falls. You take: blight ichor."
SUMMARY: 11/12 PASS, 1 FAIL
```
