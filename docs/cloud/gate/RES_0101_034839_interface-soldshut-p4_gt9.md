# Result 0101_034839_interface-soldshut-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-look-sold @ f918845c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 03:51 UTC: test_trade_and_talk_small.** What is not named here is free.

**The answer: the smith's purse is spent; the button is right.** The printed lines, whole:
```
SAYS 1.00 ST1 smith: 'iron arming sword': button still false, he says "Yours, for 476 coppers." (seen false), purse of the day 125, paid out 0, offer { "ok": true, "get_cp": 141, "cost_cp": 0, "net_cp": 141, "out_cp": 141, "error": "" }
SAYS 1.00 ST1 market: 'ash quarterstaff': button still false, he says "Yours, for 26 coppers." (seen false), purse of the day 125, paid out 0, offer { "ok": true, "get_cp": 11, "cost_cp": 0, "net_cp": 11, "out_cp": 11, "error": "" }
SAYS 1.75 ST1 smith: 'iron arming sword': button still true, he says "I can lay out no coppers more today. Take something of mine for the rest." (seen true), purse of the day 125, paid out 141, offer { "ok": false, "get_cp": 127, "cost_cp": 0, "net_cp": 127, "out_cp": 127, "error": "I can lay out no coppers more today. Take something of mine for the rest." }
SAYS 1.75 ST1 market: 'ash quarterstaff': button still false, he says "Yours, for 26 coppers." (seen false), purse of the day 125, paid out 11, offer { "ok": true, "get_cp": 10, "cost_cp": 0, "net_cp": 10, "out_cp": 10, "error": "" }
```
Of his 125 coppers a day he has paid out 141 for the same sword at text size 1.00; at 1.75 he says "I can lay out no coppers more today. Take something of mine for the rest." and that line is on the screen. So no fault of the window: the row wants a new day, or a cheaper thing, between the two sizes. (He pays 141 from a purse of 125: if the purse is meant as a limit, he went over it by 16.)
The other six red rows are those of 0da9deaa: T's talk box commit 0a1cf634 on the joined tree has all of them green (0101_035500_t-talk-box-p4_gt9).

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
