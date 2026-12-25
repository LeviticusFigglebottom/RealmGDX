# Result 1224_233500_switch-first-a_gt4 (final)
- branch: claude/pc-country-on 4d04747b0 (rows begun before 00:06 UTC on claude/cloud-t-switch d7bfed25; the commit stands in each row); run on 4d04747b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 3 not green; SCRIPT ERROR 0

**Taken by GT4: test_ws8b_valley_barrow, test_barrow_end, test_valley_save_behind_play.** What is not named here is not mine. REALM_REGION unset; a red row runs once more with REALM_REGION=0 (the rows so named).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ws8b_valley_barrow | - | PASS | 146 | 3.8 | 0 | 2828 | 4d04747b |
| test_barrow_end | - | PASS | 164 | 4.0 | 0 | 2828 | 4d04747b |
| test_valley_save_behind_play | - | RED (exit 1) | 155 | 6.9 | 0 | 1414 | 4d04747b |
| test_valley_save_behind_play.REALM_REGION=0 | - | RED (exit 1) | 127 | 7.0 | 0 | 1414 | 4d04747b |
| valley_save_copy_that_prints_what_differs | - | RED (exit 1) | 136 | 6.9 | 0 | 1414 | 4d04747b |

test_valley_save_behind_play, the failing lines:
```
FAIL V1 two days pass while it is written (4 frames, 6 of 15 parts change): the file holds the moment it was asked for ["ECON"]
```

test_valley_save_behind_play.REALM_REGION=0, the failing lines:
```
FAIL V1 two days pass while it is written (4 frames, 6 of 15 parts change): the file holds the moment it was asked for ["ECON"]
```

valley_save_copy_that_prints_what_differs, the failing lines:
```
FAIL V1 two days pass while it is written (4 frames, 6 of 15 parts change): the file holds the moment it was asked for ["ECON"]
```
