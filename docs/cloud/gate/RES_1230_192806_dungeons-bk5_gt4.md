# Result 1230_192806_dungeons-bk5_gt4 (final)
- branch: claude/prod-dungeons-r29; run on 3cd6d29b, 5060b25c, 6edb44ee, b7c48b20; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 3 not green; SCRIPT ERROR 0

**GT4 has all four shas, in the order asked, on one machine.** b7c48b20f0: **green, 28 of 28,** BK5 and BF1 too, 0 SCRIPT ERROR (its lines come with the others). To come: 3cd6d29b78, 6edb44ee05, 5060b25c1b; they stand behind the two walks of 1230_195100, which tonight's preview waits for.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_db_barrow_king on b7c48b20 | - | PASS | 167 | 3.7 | 0 | - | b7c48b20 |
| test_db_barrow_king on 3cd6d29b | - | RED (exit 1) | 162 | 3.7 | 0 | - | 3cd6d29b |
| test_db_barrow_king on 6edb44ee | - | RED (exit 1) | 162 | 3.7 | 0 | - | 6edb44ee |
| test_db_barrow_king on 5060b25c | - | RED (exit 1) | 165 | 3.7 | 0 | - | 5060b25c |

test_db_barrow_king on 3cd6d29b, the failing lines:
```
  [FAIL] BK5 beaten by one whose answer is the dodge: 107 s, 0% of his health left, 5 of his kit used, through all three phases -- boss 44%, phase 1, his blows { "dodged": 6, "hit": 1 }, flanged_mace
SUMMARY: 27/28 PASS, 1 FAIL
```

test_db_barrow_king on 6edb44ee, the failing lines:
```
  [FAIL] BK5 beaten by one whose answer is the dodge: 150 s, 0% of his health left, 5 of his kit used, through all three phases -- boss 50%, phase 1, his blows { "dodged": 7, "blocked": 1 }, flanged_mace
  [FAIL] BK5 beaten by one whose answer is the guard: 36 s, 49% of his health left, 1 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 5, "hit": 3, "blocked": 2 }, flanged_mace
  [FAIL] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath"]
SUMMARY: 25/28 PASS, 3 FAIL
```

test_db_barrow_king on 5060b25c, the failing lines:
```
  [FAIL] BK5 beaten by one whose answer is the dodge: 150 s, 0% of his health left, 5 of his kit used, through all three phases -- boss 50%, phase 1, his blows { "dodged": 7, "blocked": 1 }, flanged_mace
  [FAIL] BK5 beaten by one whose answer is the guard: 36 s, 49% of his health left, 1 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 5, "hit": 3, "blocked": 2 }, flanged_mace
  [FAIL] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath"]
SUMMARY: 25/28 PASS, 3 FAIL
```
