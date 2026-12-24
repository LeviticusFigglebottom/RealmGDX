# Result 1224_233500_switch-first-b_gt4 (part, 23:42 UTC, 4 to come)
- branch: claude/cloud-t-switch; run on d7bfed25; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 4 pass, 2 not green; SCRIPT ERROR 318

**Taken by GT4: test_barrow_keeps_him, test_barrow_mouth, test_ws8_valley_dungeon_combat, test_save_long_war, test_save_behind_play, test_n_horse_e2e, test_db_barrow_king, test_valley_site_dungeons_live_backend, test_qa_first_hour_and_save_fuzz_bot, test_two_slot_valley_soak, test_inn_purse, test_ws9_census_dungeon.** What is not named here is not mine. REALM_REGION unset; a red row runs once more with REALM_REGION=0 (the rows so named).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ws8_valley_dungeon_combat | - | PASS | 115 | 3.6 | 0 | 1414 | d7bfed25 |
| test_barrow_mouth | - | PASS | 248 | 4.1 | 0 | 4242 | d7bfed25 |
| test_save_long_war | - | RED (exit 1) | 158 | 3.9 | 159 | 1414 | d7bfed25 |
| test_barrow_keeps_him | - | PASS | 471 | 3.8 | 0 | 1414 | d7bfed25 |
| test_n_horse_e2e | --fixed-fps 60 | PASS | 227 | 4.2 | 0 | 1414 | d7bfed25 |
| test_save_long_war.REALM_REGION=0 | - | RED (exit 1) | 105 | 4.0 | 159 | 1414 | d7bfed25 |

test_save_long_war, the failing lines:
```
FAIL LW1 thirty days and six nights into a war: the save is 3.7 MB
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
```

test_save_long_war.REALM_REGION=0, the failing lines:
```
FAIL LW1 thirty days and six nights into a war: the save is 3.7 MB
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
```

To come: test_save_behind_play, test_db_barrow_king, test_valley_site_dungeons_live_backend, test_qa_first_hour_and_save_fuzz_bot
