# Result 1230_192806_dungeons-bk5_gt4 (final)
- branch: claude/prod-dungeons-r29; run on 3cd6d29b, 5060b25c, 6edb44ee, b1495e93, b7c48b20; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 4 not green; SCRIPT ERROR 0

**The first red is b1495e93d4 (run besides your four), with the dodger alone; the guard comes with 6edb44ee05 or a commit after 3cd6d29b78.** One run each, all on one machine, 0 SCRIPT ERROR.

| sha | SUMMARY | dodge | guard | the sweep and the dark came | BF1 |
|---|---|---|---|---|---|
| b7c48b20f0 | 28/28 | beats him, 64 s, 13 % left | beats him | yes | green |
| b1495e93d4 | 27/28 | **falls, 107 s, king at 44 %** | beats him | yes | green |
| 3cd6d29b78 | 27/28 | **falls, 107 s, king at 44 %** | beats him | yes | green |
| 6edb44ee05 | 25/28 | **falls, 150 s, king at 50 %** | **red: beats him in 36 s, but not by guarding (5 parried, 2 blocked)** | **red: no sweep came** | green |
| 5060b25c1b | 25/28 | the same as 6edb44ee05 to the last figure | the same | the same | green |

- **It is b1495e93d4** ("The king rises out of his ship, his rowers wake, her mast comes down; no two blows of a lord and his people land together ..."), the first of the two commits between: 27 of 28 there, the dodger falls in 107 s with the king at 44 %, every line the same as on 3cd6d29b78. The bots' commit after it changes nothing in this suite.
- BF1 is green on all four, so what turned it red on e92107fb2a came after 5060b25c1b or beside it.

b7c48b20:
```
[PASS] BK5 beaten by one whose answer is the parry: 22 s, 53% of his health left, 1 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 5, "hit": 2 }, flanged_mace
[PASS] BK5 beaten by one whose answer is the dodge: 64 s, 13% of his health left, 5 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "dodged": 9, "hit": 4 }, flanged_mace
[PASS] BK5 beaten by one whose answer is the guard: 73 s, 52% of his health left, 3 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "blocked": 6, "guard_break": 2, "hit": 2, "parried": 1, "dodged": 1 }, flanged_mace
[PASS] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "tell_sweep"]
[PASS] BK5 one who reads nothing and never raises his guard falls to him in 9 s -- boss at 50%
[PASS] BF1 planted: with blows that weigh nothing the stranger stands
SUMMARY: 28/28 PASS, 0 FAIL
```

3cd6d29b:
```
[PASS] BK5 beaten by one whose answer is the parry: 39 s, 60% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 6, "hit": 1 }, flanged_mace
[FAIL] BK5 beaten by one whose answer is the dodge: 107 s, 0% of his health left, 5 of his kit used, through all three phases -- boss 44%, phase 1, his blows { "dodged": 6, "hit": 1 }, flanged_mace
[PASS] BK5 beaten by one whose answer is the guard: 36 s, 50% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "blocked": 8, "guard_break": 1, "hit": 1, "missed": 2, "dodged": 1 }, flanged_mace
[PASS] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath", "tell_sweep"]
[PASS] BK5 one who reads nothing and never raises his guard falls to him in 10 s -- boss at 50%
[PASS] BF1 planted: with blows that weigh nothing the stranger stands
SUMMARY: 27/28 PASS, 1 FAIL
```

6edb44ee:
```
[PASS] BK5 beaten by one whose answer is the parry: 39 s, 70% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 6, "hit": 1 }, flanged_mace
[FAIL] BK5 beaten by one whose answer is the dodge: 150 s, 0% of his health left, 5 of his kit used, through all three phases -- boss 50%, phase 1, his blows { "dodged": 7, "blocked": 1 }, flanged_mace
[FAIL] BK5 beaten by one whose answer is the guard: 36 s, 49% of his health left, 1 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 5, "hit": 3, "blocked": 2 }, flanged_mace
[FAIL] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath"]
[PASS] BK5 one who reads nothing and never raises his guard falls to him in 10 s -- boss at 50%
[PASS] BF1 planted: with blows that weigh nothing the stranger stands
SUMMARY: 25/28 PASS, 3 FAIL
```

5060b25c:
```
[PASS] BK5 beaten by one whose answer is the parry: 39 s, 70% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 6, "hit": 1 }, flanged_mace
[FAIL] BK5 beaten by one whose answer is the dodge: 150 s, 0% of his health left, 5 of his kit used, through all three phases -- boss 50%, phase 1, his blows { "dodged": 7, "blocked": 1 }, flanged_mace
[FAIL] BK5 beaten by one whose answer is the guard: 36 s, 49% of his health left, 1 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 5, "hit": 3, "blocked": 2 }, flanged_mace
[FAIL] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath"]
[PASS] BK5 one who reads nothing and never raises his guard falls to him in 10 s -- boss at 50%
[PASS] BF1 planted: with blows that weigh nothing the stranger stands
SUMMARY: 25/28 PASS, 3 FAIL
```

b1495e93:
```
[PASS] BK5 beaten by one whose answer is the parry: 39 s, 60% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 6, "hit": 1 }, flanged_mace
[FAIL] BK5 beaten by one whose answer is the dodge: 107 s, 0% of his health left, 5 of his kit used, through all three phases -- boss 44%, phase 1, his blows { "dodged": 6, "hit": 1 }, flanged_mace
[PASS] BK5 beaten by one whose answer is the guard: 36 s, 50% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "blocked": 8, "guard_break": 1, "hit": 1, "missed": 2, "dodged": 1 }, flanged_mace
[PASS] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath", "tell_sweep"]
[PASS] BK5 one who reads nothing and never raises his guard falls to him in 10 s -- boss at 50%
[PASS] BF1 planted: with blows that weigh nothing the stranger stands
SUMMARY: 27/28 PASS, 1 FAIL
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_db_barrow_king on b7c48b20 | - | PASS | 167 | 3.7 | 0 | - | b7c48b20 |
| test_db_barrow_king on 3cd6d29b | - | RED (exit 1) | 162 | 3.7 | 0 | - | 3cd6d29b |
| test_db_barrow_king on 6edb44ee | - | RED (exit 1) | 162 | 3.7 | 0 | - | 6edb44ee |
| test_db_barrow_king on 5060b25c | - | RED (exit 1) | 165 | 3.7 | 0 | - | 5060b25c |
| test_db_barrow_king on b1495e93 | - | RED (exit 1) | 170 | 3.7 | 0 | - | b1495e93 |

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

test_db_barrow_king on b1495e93, the failing lines:
```
  [FAIL] BK5 beaten by one whose answer is the dodge: 107 s, 0% of his health left, 5 of his kit used, through all three phases -- boss 44%, phase 1, his blows { "dodged": 6, "hit": 1 }, flanged_mace
SUMMARY: 27/28 PASS, 1 FAIL
```
