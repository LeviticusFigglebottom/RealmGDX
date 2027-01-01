# Result 0101_idle_sk-after-nevergreen_gt5 (partial, 16:05 UTC, by GT5; 6 of 17)
- taken by GT5, 2027-01-01 15:38 UTC
- branch: claude/cloud-sk-after @ 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_camp_wrong_e2e | PASS | 227 | 4.4 | 0 | 0 |
| test_common_things | PASS | 101 | 3.6 | 0 | 0 |
| test_db_barrow_e2e | **red** (exit 1) | 236 | 5.2 | 0 | 0 |
| test_dg_bodies_steep | **red** (exit 1) | 474 | 3.9 | 0 | 0 |
| test_db_barrow_e2e_again | **red** (exit 1) | 291 | 5.2 | 0 | 0 |
| test_dg_perils_beasts_e2e | **red** (exit 1) | 565 | 5.6 | 0 | 2 |

Still to come: test_ease_after_bout, test_guild_live, test_kin_greets_servant, test_life_lines, test_life_thief_country, test_n_country_family, test_n_country_family_e2e, test_n_hall_board, test_pack_whole_e2e, test_pleas_chronicle, test_pleas_left

### test_db_barrow_e2e: failing lines
```
  [FAIL] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth (0.6 m from it, learnt true)
SUMMARY: 13/14 PASS, 1 FAIL
```

### test_dg_bodies_steep: failing lines
```
FAIL ST2 hillfort down_back 112 to its things  [act:read at (1.4, 3.0, 19.8), he at (2.2, 2.1, 10.9)]
```

### test_db_barrow_e2e_again: failing lines
```
  [FAIL] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth (0.6 m from it, learnt true)
SUMMARY: 13/14 PASS, 1 FAIL
```

### test_dg_perils_beasts_e2e: failing lines
```
  [FAIL] COME :: beasts raid the place within 200 days (holds false, with the fault false)
```

## Notes
- Nobody asked for these: suites that stood on no page as green, run on SK's after build 070e4a28 while the queue was empty. **test_dg_bodies_steep, 77 of 78:** hillfort down_back 112, he does not come to one of its things (act:read at (1.4, 3.0, 19.8); he stops at (2.2, 2.1, 10.9), 9 m before it). Every other steep place can be walked. **test_db_barrow_e2e, 13 of 14:** BE2: the tally is read and learnt, only the notice "Learnt:" was not seen within 300 frames; runs again. test_camp_wrong_e2e and test_common_things are green.
- test_dg_bodies_steep's hillfort row is **old**: the same numbers on 86ae5988 and 6cde8006 (GT13). Nothing new with this build.
- **CORRECTION to BE2 in test_db_barrow_e2e: I wrote that no notice was seen. One was:** the log has "You know now how Orrin Fordkeeper may be fought." at the right moment, in both runs. The test still waits for the old beginning "Learnt:" (boss_text.json `learnt_toast`). So the test's word is out of date, the game is right; it was green last on 371af410 (31 December). test_dg_perils_beasts_e2e, COME (beasts raid the place within 200 days: no): on no page green, old.
