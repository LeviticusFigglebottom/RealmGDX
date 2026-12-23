# Result 1223_100128_creatures (final, 16:09 UTC, by GT3)
- branch: claude/prod-lord-probe @ 09573912b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_lord_fights 87 of 88: LF4, the bog hag stands 4.54 m high in a hall 3.6 m high.** Every other of the 15 lords passes LF1 to LF5. It is a measure, not a time, so load has no part in it; a second run follows. roost_dragon is not laid out in this hall (hearth_drake stands there), the test's own remark.

**test_db_boss_duels 10 of 11 (DD1): four falls of 75: barrow_king by dodge (boss left at 27 %) and by guard (49 %), gaoler by dodge (6 %), grey_lady by guard (13 %).** In 1223_054502 it was also four: barrow_king and gaoler by dodge, grey_lady by dodge and guard; so barrow_king by guard is new and grey_lady by dodge is won now.

Second run of test_lord_fights: the same one row (LF4, bog hag), 87 of 88.

test_db_boss_duels was not run a second time here: 1223_103434_lordfights asks for it on the newer 5e4a8599, which replaces it.

2 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_boss_duels | **red** | 887 | 3.7 | 1 |
| test_db_bosses_unit | PASS | 27 | 1.9 | 2 |
| test_db_trophy | PASS | 167 | 2.5 | 2 |
| test_lord_fights | **red** | 272 | 2.5 | 0 |
| test_lord_fights.run2 | **red** | 296 | 2.4 | 3 |

test_db_boss_duels:
```
  [FAIL] DD1 whoever reads it beats every boss (25), by parry, by dodge and by guard -- ["barrow_king/dodge:fell boss 27%", "barrow_king/guard:fell boss 49%", "gaoler/dodge:fell boss 6%", "grey_lady/guard:fell boss 13%"]
SUMMARY: 10/11 PASS, 1 FAIL
```

test_lord_fights:
```
  [FAIL] bog_hag: LF4 his hall holds him -- 14.0 x 3.6 m; he 4.54 high, 2.84 to a side (size 1.00), low
SUMMARY: 87/88 PASS, 1 FAIL
```

test_lord_fights.run2:
```
  [FAIL] bog_hag: LF4 his hall holds him -- 14.0 x 3.6 m; he 4.54 high, 2.84 to a side (size 1.00), low
SUMMARY: 87/88 PASS, 1 FAIL
```
