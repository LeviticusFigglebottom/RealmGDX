# Result 1224_233500_switch-first-a_gt4 (final)
- branch: claude/pc-country-on 4d04747b0 (rows begun before 00:06 UTC on claude/cloud-t-switch d7bfed25; the commit stands in each row); run on 4d04747b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 3 not green; SCRIPT ERROR 0

**Taken by GT4: test_ws8b_valley_barrow, test_barrow_end, test_valley_save_behind_play.** What is not named here is not mine. REALM_REGION unset; a red row runs once more with REALM_REGION=0 (the rows so named).

**test_valley_save_behind_play, 3 of 4: not the switch's; V1 is red with REALM_REGION=0 too** (green on older trees, 22 and 23 December). **What is in the file and was not so at the moment the save was asked for, by a local copy of the test that prints it: only the valley's market** (ECON, `valley_surfaces.market`): grain in stock 212 when it was asked for, 20 in the file; its price 2658 then, 2977 in the file. Everything else of ECON and all the other 14 parts are of the right moment. `ValleySurfaces.to_dict` copies the market, so it is not a list held by reference. Open, not traced: either something on the way of `request_valley_autosave` brings the market up to the Chronicle's prices before it is written (then a save changes what the shop holds), or it is written after the test's two days. A loaded game would have another price and stock than the one he saved in.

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
