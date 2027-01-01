# Result 0101_034839_interface-soldshut-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-look-sold @ f918845c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 03:51 UTC: test_trade_and_talk_small.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_trade_and_talk_small | f918845c | **FAIL** rc=7 | 213 | 5.0 | 0 |

**test_trade_and_talk_small** @ f918845c (rc=7, 213 s)
```
  FAIL: 1.00 ST2 smith: no cut words at text 1.00 on (914, 514): 1, hidden Window/Column/Content/Columns/Theirs/@Label@2078 'Has 125 coppers to spend on you today' (1 > 0)
  FAIL: 1.00 ST2 market: no cut words at text 1.00 on (914, 514): 1, hidden Window/Column/Content/Columns/Theirs/@Label@3644 'Has 125 coppers to spend on you today' (1 > 0)
  FAIL: 1.75 ST2 smith: no cut words at text 1.75 on (914, 514): 2, mid_word Window/Column/Content/Columns/Middle/Tag/@VBoxContainer@6665/TagScroll/@VBoxContainer@6670/CardStats/@Label@6732 'armour' (100 > 98); mid_word Window/Column/Content/Columns/Middle/Tag/@VBoxContainer@6665/TagScroll/@VBoxContainer@6670/CardStats/@Label@6723 'Damage' (110 > 98)
  FAIL: 1.75 ST1 smith: 'iron arming sword' is sold shut
  FAIL: 1.75 ST2 market: no cut words at text 1.75 on (914, 514): 2, mid_word Window/Column/Content/Columns/Middle/Tag/@VBoxContainer@7940/TagScroll/@VBoxContainer@7945/CardStats/@Label@8011 'armour' (100 > 98); mid_word Window/Column/Content/Columns/Middle/Tag/@VBoxContainer@7940/TagScroll/@VBoxContainer@7945/CardStats/@Label@8002 'Damage' (110 > 98)
  FAIL: 1.75 ST3 orin_forge: the pointer gets hold of all 16 rows ["5. Tell me about yourself. (the wheel does not bring it into view)", "6. Small talk. (the wheel does not bring it into view)", "7. What will the weather do? (the wheel does not bring it into view)", "8. What do you make of the rulers here? (the wheel does not bring it into view)", "(Bribe) (the wheel does not bring it into view)", "(Threaten) (the wheel does not bring it into view)", "Would you show me how you work the iron? (the wheel does not bring it into view)", "Farewell. (the wheel does not bring it into view)"]
  FAIL: 1.75 ST3 rowan_ash: the pointer gets hold of all 18 rows ["5. Tell me about someone. (the wheel does not bring it into view)", "6. Tell me about yourself. (the wheel does not bring it into view)", "7. Small talk. (the wheel does not bring it into view)", "8. What will the weather do? (the wheel does not bring it into view)", "9. What do you make of the rulers here? (the wheel does not bring it into view)", "(Charm) (the wheel does not bring it into view)", "(Bribe) (the wheel does not bring it into view)", "(Threaten) (the wheel does not bring it into view)", "Would you teach me to kee
```
