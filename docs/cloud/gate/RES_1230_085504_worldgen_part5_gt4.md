# Result 1230_085504_worldgen_part5_gt4 (final)
- branch: claude/prod-country-b11; run on a304b320; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

- added at 08:58 UTC: test_ground_shortcuts (the same short ways to the ground that the join touched). test_horse_ground is the suite that holds the horse on the whole basin, bridges and river, against the full reckoning.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_culture_halls | - | PASS | 262 | 3.1 | 0 | - | a304b320 |
| test_horse_ground | - | PASS | 401 | 5.0 | 0 | 2 | a304b320 |
