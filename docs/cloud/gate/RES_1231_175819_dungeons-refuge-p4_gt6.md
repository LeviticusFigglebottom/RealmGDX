# Result 1231_175819_dungeons-refuge-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-dungeons-trial3-p4 @ e97fa1a4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_db_barrow_refuge, test_barrow_halls, test_db_barrow_king, 18:01 UTC. **What is not named here is free.**

**test_db_barrow_king, 27 of 28; the one red is a tie in the test's count, not a lost fight.** BK5 "answer is the guard": he wins in 21 s with 94 % of his health left, through all three phases; the parry's 20 s passes the same band of seconds. `answered_by` asks that blocked be strictly more than parried, and it is 3 against 3. The dodger, who fell on b1495e93 and after (1230_192806), wins here: 65 s, 74 % left. **On the parent c0846200 three BK5 rows are red** (row "parent" below): the dodger falls after 132 s with the king at 28 %, the guard has the same kind of count (parried 5, blocked 2), and the sweep never came. So the guard's row is not new with this branch, and the other two are green here. One run each.

**test_db_barrow_refuge, 13 of 13, whole output below (845 s; nothing is printed for the first ten minutes).** One thing to know: RF5 "the way back is clear when nobody lives on it, and not before" passed with "0 lived there". In this barrow nobody lived on the way back to begin with, so the half "and not before" was not tried.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_barrow_refuge | e97fa1a4 | pass | 845 | 4.0 | 0 |
| test_barrow_halls | e97fa1a4 | pass | 502 | 4.0 | 0 |
| test_db_barrow_king | e97fa1a4 | **FAIL** rc=1 | 154 | 4.1 | 0 |
| test_db_barrow_king (parent) | c0846200 | **FAIL** rc=1 | 154 | 4.1 | 0 |

test_db_barrow_refuge @ e97fa1a4, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
== test_db_barrow_refuge ==
  [PASS] RF1 every barrow has its chamber, and its floor is walked to -- none []; hosts { "larder/2 ways": 3, "guardroom/2 ways": 6, "vestibule/1 ways": 5, "barracks/2 ways": 4, "study/2 ways": 4, "barracks/4 ways": 1, "study/3 ways": 1 }
  [PASS] RF1 the place walks clean, and the king is never on the way to it -- [] []
  [PASS] RF2 nobody lives otherwise for it, nor does the king sit elsewhere -- []
  [PASS] RF2 a journey from before it has none
  [PASS] RF2 and beside the chamber the new barrow is the old one -- 0 voxels differ elsewhere
  [PASS] RP1 a chamber whose doorway was never cut is not walked into
  [PASS] RF3 shut: the leaf stands in the way, and the dwellers' ways end at it -- 2.6 m from the door to him
  [PASS] RF4 the key is offered before the door -- { &"kind": "r", &"id": "r|door", &"pos": (8196.281, 2.51875, -0.21875) } '[@interact] Open the door'
  [PASS] RF4 a voice takes prompt and key over, and opens nothing by itself -- [&"prompt", &"use"]
  [PASS] RF5 the way back is clear when nobody lives on it, and not before -- 0 lived there
  [PASS] RF3 opened: told once, and the dwellers' ways run through
  [PASS] RF3 a save that knows nothing of it has it shut
  [PASS] RF3 built again it stands open -- ["schema_version", "sites", "plans"]
SUMMARY: 13 PASS, 0 FAIL
```

**test_db_barrow_king** @ e97fa1a4 (rc=1, 154 s)
```
  [FAIL] BK5 beaten by one whose answer is the guard: 21 s, 94% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 3, "blocked": 3, "guard_break": 1 }, flanged_mace
SUMMARY: 27/28 PASS, 1 FAIL
```

**test_db_barrow_king (parent)** @ c0846200 (rc=1, 154 s)
```
  [FAIL] BK5 beaten by one whose answer is the dodge: 132 s, 0% of his health left, 5 of his kit used, through all three phases -- boss 28%, phase 2, his blows { "dodged": 7 }, flanged_mace
  [FAIL] BK5 beaten by one whose answer is the guard: 29 s, 78% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 5, "missed": 1, "blocked": 2 }, flanged_mace
  [FAIL] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath"]
  [FAIL] BF1 planted: with blows that weigh nothing the stranger stands
SUMMARY: 24/28 PASS, 4 FAIL
```

test_db_barrow_king (parent) @ c0846200, lines asked for:
```
  [PASS] BK5 beaten by one whose answer is the parry: 62 s, 71% of his health left, 2 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 8, "hit": 1 }, flanged_mace
  [FAIL] BK5 beaten by one whose answer is the dodge: 132 s, 0% of his health left, 5 of his kit used, through all three phases -- boss 28%, phase 2, his blows { "dodged": 7 }, flanged_mace
  [FAIL] BK5 beaten by one whose answer is the guard: 29 s, 78% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 5, "missed": 1, "blocked": 2 }, flanged_mace
  [FAIL] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath"]
  [PASS] BK5 one who reads nothing and never raises his guard falls to him in 21 s -- boss at 47%
```
