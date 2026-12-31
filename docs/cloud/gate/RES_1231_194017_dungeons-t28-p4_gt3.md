# Result 1231_194017_dungeons-t28-p4_gt3 (final, 19:50 UTC, by GT3)
- branch: claude/prod-dungeons-trial28-p4 @ 234745188; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```
TABLE game out1n6 reader new won 10 of 10   [guard_up_tell0.2]
TABLE game out1n6 reader new won 10 of 10   [guard_up_tell0.35]
TABLE game out1n6 reader new won 9 of 10   [guard_up_tell0.5]
```

**The new rule does not make the shield dearer: 10, 10 and 9 of 10, and he has as much health left as before (t23), or more.** The fights are only longer.

| run | won | different fights | seconds | king left | hero left |
|---|---|---|---|---|---|
| guard_up_tell0.2 | 10 of 10 | 10 | 49 (40 to 56) | 0 % | 61 % |
| guard_up_tell0.35 | 10 of 10 | 10 | 45 (38 to 52) | 0 % | 61 % |
| guard_up_tell0.5 | 9 of 10 | 10 | 42 (38 to 45) | 1 % | 54 % |

The same three runs before (t23, 4788cc6b7) and now, ten fights each. "Hit" is a blow of the king's that landed past the guard; health lost is per fight:

| signs read | guard broken | hit | dodged | lost to the king | lost to his people |
|---|---|---|---|---|---|
| 0.2 before / now | 22 / 38 | 25 / 13 | 3 / 18 | 54 / 45 | 32 / 48 |
| 0.35 | 20 / 19 | 30 / 15 | 4 / 27 | 65 / 48 | 31 / 41 |
| 0.5 | 18 / 8 | 31 / 19 | 5 / 30 | 66 / 57 | 29 / 41 |

- **The king does him less harm than before.** Fewer of his blows land, about half as many, though at 0.2 the guard breaks far oftener. So the stroke into the broken guard is mostly not landing: either it does not come within the 1.3 s, or it comes and misses.
- **The sweep that no guard holds is dodged, not taken:** dodges rise from 3 to 5 up to 18 to 30, also for one who reads only a fifth of the signs. He seems to answer a sweep by stepping away whatever he has read; if this reader always knows a sweep, his 0.2 is not honest for it.
- What he loses more is to the rowers, because the fight lasts longer.
- Draughts used: about 1.2 a fight, before and now.

(Counts are from the logs; the two "because" are my reading of them, not tried.)

**Every line, whole, of the runs that have ended:**

guard_up_tell0.2
```
DUEL game out1n6 reader new seed 7: WON 51 s king 0% hero 60% phase 2 kit 2 king's { "blocked": 11, "guard_break": 5, "hit": 2, "parried": 1 } hurt by { "king:": 42.6, "king:heavy": 11.8, "barrow_skeleton_1": 52.0, "barrow_skeleton_2": 23.8 } n { "king:": 8, "king:heavy": 5, "barrow_skeleton_1": 8, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 1: WON 40 s king 0% hero 52% phase 2 kit 0 king's { "blocked": 11, "guard_break": 1, "dodged": 3 } hurt by { "king:": 9.7, "king:heavy": 9.3, "barrow_skeleton_1": 19.5, "barrow_skeleton_2": 10.2 } n { "king:": 7, "king:heavy": 4, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 2: WON 44 s king 0% hero 57% phase 2 kit 1 king's { "blocked": 9, "hit": 2, "guard_break": 4, "dodged": 2 } hurt by { "king:": 27.2, "king:heavy": 6.8, "king:sweep": 20.5, "barrow_skeleton_1": 26.1, "barrow_skeleton_2": 7.8 } n { "king:": 7, "king:heavy": 3, "king:sweep": 1, "barrow_skeleton_1": 4, "barrow_skeleton_2": 1 }
DUEL game out1n6 reader new seed 3: WON 49 s king 0% hero 69% phase 2 kit 2 king's { "blocked": 10, "hit": 3, "dodged": 3, "guard_break": 2 } hurt by { "king:": 43.7, "king:heavy": 12.2, "king:sweep": 20.5, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 20.0, "barrow_skeleton_3": 10.1 } n { "king:": 7, "king:heavy": 5, "king:sweep": 1, "barrow_skeleton_1": 2, "barrow_skeleton_2": 4, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 4: WON 53 s king 0% hero 52% phase 2 kit 1 king's { "blocked": 13, "guard_break": 5, "hit": 2, "dodged": 1 } hurt by { "king:": 44.9, "king:heavy": 11.8, "barrow_skeleton_1": 17.5, "barrow_skeleton_2": 7.7, "barrow_skeleton_3": 12.1 } n { "king:": 10, "king:heavy": 5, "barrow_skeleton_1": 3, "barrow_skeleton_2": 1, "barrow_skeleton_3": 3 }
DUEL game out1n6 reader new seed 5: WON 47 s king 0% hero 50% phase 2 kit 0 king's { "blocked": 13, "dodged": 2, "guard_break": 3 } hurt by { "king:": 11.2, "king:heavy": 12.1, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 4.0, "barrow_skeleton_3": 8.2 } n { "king:": 8, "king:heavy": 5, "barrow_skeleton_1": 2, "barrow_skeleton_2": 2, "barrow_skeleton_3": 1 }
DUEL game out1n6 reader new seed 6: WON 48 s king 0% hero 67% phase 2 kit 1 king's { "blocked": 11, "guard_break": 5, "parried": 1, "dodged": 1 } hurt by { "king:": 9.5, "king:heavy": 9.7, "barrow_skeleton_1": 17.9, "barrow_skeleton_2": 41.3 } n { "king:": 7, "king:heavy": 4, "barrow_skeleton_1": 3, "barrow_skeleton_2": 6 }
DUEL game out1n6 reader new seed 8: WON 52 s king 0% hero 69% phase 2 kit 2 king's { "blocked": 10, "dodged": 3, "guard_break": 3, "hit": 2, "parried": 1 } hurt by { "king:": 25.8, "king:heavy": 39.5, "barrow_skeleton_1": 24.3, "barrow_skeleton_2": 19.7, "barrow_skeleton_3": 11.9 } n { "king:": 7, "king:heavy": 5, "barrow_skeleton_1": 3, "barrow_skeleton_2": 4, "barrow_skeleton_3": 3 }
DUEL game out1n6 reader new seed 9: WON 51 s king 0% hero 69% phase 2 kit 2 king's { "blocked": 12, "dodged": 2, "guard_break": 3, "hit": 2 } hurt by { "king:": 50.1, "king:heavy": 9.7, "barrow_skeleton_1": 27.5, "barrow_skeleton_2": 34.1 } n { "king:": 10, "king:heavy": 4, "barrow_skeleton_1": 5, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 10: WON 56 s king 0% hero 65% phase 2 kit 1 king's { "blocked": 14, "guard_break": 7, "dodged": 1 } hurt by { "king:": 13.9, "king:heavy": 9.8, "barrow_skeleton_1": 14.3, "barrow_skeleton_2": 9.8, "barrow_skeleton_3": 33.3 } n { "king:": 10, "king:heavy": 4, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2, "barrow_skeleton_3": 5 }
TABLE game out1n6 reader new won 10 of 10
```

guard_up_tell0.35
```
DUEL game out1n6 reader new seed 7: WON 47 s king 0% hero 50% phase 2 kit 1 king's { "blocked": 11, "dodged": 3, "hit": 1, "guard_break": 3 } hurt by { "king:": 8.2, "king:heavy": 12.4, "barrow_skeleton_1": 26.2, "king:sweep": 22.8, "barrow_skeleton_2": 15.8, "barrow_skeleton_3": 10.2 } n { "king:": 6, "king:heavy": 5, "barrow_skeleton_1": 4, "king:sweep": 1, "barrow_skeleton_2": 2, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 1: WON 44 s king 0% hero 69% phase 2 kit 1 king's { "blocked": 9, "dodged": 3, "hit": 2, "parried": 1, "guard_break": 1 } hurt by { "king:": 9.9, "king:heavy": 15.1, "barrow_skeleton_1": 23.8, "king:sweep": 22.4, "barrow_skeleton_2": 5.8 } n { "king:": 7, "king:heavy": 3, "barrow_skeleton_1": 3, "king:sweep": 1, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 2: WON 38 s king 0% hero 48% phase 2 kit 2 king's { "blocked": 4, "hit": 5, "dodged": 2, "parried": 1 } hurt by { "king:": 58.9, "king:heavy": 33.7, "king:sweep": 20.5, "barrow_skeleton_1": 25.9, "barrow_skeleton_2": 3.8 } n { "king:": 5, "king:heavy": 3, "king:sweep": 1, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 3: WON 46 s king 0% hero 75% phase 2 kit 2 king's { "blocked": 9, "hit": 3, "dodged": 4, "guard_break": 1 } hurt by { "king:": 23.6, "king:heavy": 9.7, "king:sweep": 46.6, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 20.0 } n { "king:": 6, "king:heavy": 4, "king:sweep": 2, "barrow_skeleton_1": 2, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 4: WON 38 s king 0% hero 49% phase 2 kit 0 king's { "blocked": 10, "dodged": 3, "guard_break": 1 } hurt by { "king:": 11.6, "king:heavy": 4.8, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 19.6 } n { "king:": 8, "king:heavy": 2, "barrow_skeleton_1": 2, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 5: WON 47 s king 0% hero 50% phase 2 kit 0 king's { "blocked": 13, "dodged": 2, "guard_break": 3 } hurt by { "king:": 11.2, "king:heavy": 12.1, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 4.0, "barrow_skeleton_3": 8.2 } n { "king:": 8, "king:heavy": 5, "barrow_skeleton_1": 2, "barrow_skeleton_2": 2, "barrow_skeleton_3": 1 }
DUEL game out1n6 reader new seed 6: WON 38 s king 0% hero 80% phase 2 kit 1 king's { "blocked": 9, "guard_break": 2, "parried": 1, "dodged": 2 } hurt by { "king:": 9.5, "king:heavy": 4.7, "barrow_skeleton_1": 17.9, "barrow_skeleton_2": 33.6 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 8: WON 52 s king 0% hero 69% phase 2 kit 2 king's { "blocked": 10, "dodged": 3, "guard_break": 3, "hit": 2, "parried": 1 } hurt by { "king:": 25.8, "king:heavy": 39.5, "barrow_skeleton_1": 24.3, "barrow_skeleton_2": 19.7, "barrow_skeleton_3": 11.9 } n { "king:": 7, "king:heavy": 5, "barrow_skeleton_1": 3, "barrow_skeleton_2": 4, "barrow_skeleton_3": 3 }
DUEL game out1n6 reader new seed 9: WON 51 s king 0% hero 69% phase 2 kit 2 king's { "blocked": 12, "dodged": 2, "guard_break": 3, "hit": 2 } hurt by { "king:": 50.1, "king:heavy": 9.7, "barrow_skeleton_1": 27.5, "barrow_skeleton_2": 34.1 } n { "king:": 10, "king:heavy": 4, "barrow_skeleton_1": 5, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 10: WON 45 s king 0% hero 54% phase 2 kit 0 king's { "blocked": 11, "guard_break": 2, "dodged": 3, "parried": 1 } hurt by { "king:": 11.1, "king:heavy": 7.2, "barrow_skeleton_1": 14.3, "barrow_skeleton_2": 10.3, "barrow_skeleton_3": 3.9 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2, "barrow_skeleton_3": 2 }
TABLE game out1n6 reader new won 10 of 10
```

guard_up_tell0.5
```
DUEL game out1n6 reader new seed 7: WON 38 s king 0% hero 74% phase 2 kit 1 king's { "blocked": 10, "dodged": 4, "hit": 1 } hurt by { "king:": 28.0, "king:heavy": 9.8, "barrow_skeleton_1": 26.2, "barrow_skeleton_2": 7.7 } n { "king:": 7, "king:heavy": 4, "barrow_skeleton_1": 4, "barrow_skeleton_2": 1 }
DUEL game out1n6 reader new seed 1: WON 44 s king 0% hero 69% phase 2 kit 1 king's { "blocked": 9, "dodged": 3, "hit": 2, "parried": 1, "guard_break": 1 } hurt by { "king:": 9.9, "king:heavy": 15.1, "barrow_skeleton_1": 23.8, "king:sweep": 22.4, "barrow_skeleton_2": 5.8 } n { "king:": 7, "king:heavy": 3, "barrow_skeleton_1": 3, "king:sweep": 1, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 2: WON 38 s king 0% hero 48% phase 2 kit 2 king's { "blocked": 4, "hit": 5, "dodged": 2, "parried": 1 } hurt by { "king:": 58.9, "king:heavy": 33.7, "king:sweep": 20.5, "barrow_skeleton_1": 25.9, "barrow_skeleton_2": 3.8 } n { "king:": 5, "king:heavy": 3, "king:sweep": 1, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 3: WON 44 s king 0% hero 48% phase 2 kit 1 king's { "blocked": 9, "hit": 2, "dodged": 5 } hurt by { "king:": 13.2, "king:heavy": 9.5, "king:sweep": 20.5, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 39.4 } n { "king:": 6, "king:heavy": 4, "king:sweep": 1, "barrow_skeleton_1": 2, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 4: WON 38 s king 0% hero 49% phase 2 kit 0 king's { "blocked": 10, "dodged": 3, "guard_break": 1 } hurt by { "king:": 11.6, "king:heavy": 4.8, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 19.6 } n { "king:": 8, "king:heavy": 2, "barrow_skeleton_1": 2, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 5: dead 45 s king 13% hero 0% phase 2 kit 5 king's { "blocked": 7, "dodged": 2, "hit": 6, "guard_break": 1, "downed": 1 } hurt by { "king:": 25.0, "king:heavy": 64.0, "barrow_skeleton_1": 15.5, "king:sweep": 101.5, "barrow_skeleton_2": 33.9, "barrow_skeleton_3": 10.0 } n { "king:": 6, "king:heavy": 4, "barrow_skeleton_1": 2, "king:sweep": 4, "barrow_skeleton_2": 5, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 6: WON 38 s king 0% hero 80% phase 2 kit 1 king's { "blocked": 9, "guard_break": 2, "parried": 1, "dodged": 2 } hurt by { "king:": 9.5, "king:heavy": 4.7, "barrow_skeleton_1": 17.9, "barrow_skeleton_2": 33.6 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 8: WON 43 s king 0% hero 58% phase 2 kit 2 king's { "blocked": 9, "dodged": 3, "hit": 3 } hurt by { "king:": 33.2, "king:heavy": 37.3, "barrow_skeleton_1": 24.3, "barrow_skeleton_2": 37.7 } n { "king:": 8, "king:heavy": 4, "barrow_skeleton_1": 3, "barrow_skeleton_2": 7 }
DUEL game out1n6 reader new seed 9: WON 45 s king 0% hero 55% phase 2 kit 0 king's { "blocked": 10, "dodged": 3, "parried": 1, "guard_break": 1 } hurt by { "king:": 8.2, "king:heavy": 9.6, "barrow_skeleton_1": 13.9, "barrow_skeleton_2": 10.3, "barrow_skeleton_3": 3.9 } n { "king:": 6, "king:heavy": 4, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 10: WON 45 s king 0% hero 54% phase 2 kit 0 king's { "blocked": 11, "guard_break": 2, "dodged": 3, "parried": 1 } hurt by { "king:": 11.1, "king:heavy": 7.2, "barrow_skeleton_1": 14.3, "barrow_skeleton_2": 10.3, "barrow_skeleton_3": 3.9 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2, "barrow_skeleton_3": 2 }
TABLE game out1n6 reader new won 9 of 10
```

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| guard_up_tell0.2 | PASS | 76 | 3.7 | 1 |
| guard_up_tell0.35 | PASS | 83 | 3.7 | 1 |
| guard_up_tell0.5 | PASS | 74 | 3.7 | 1 |
| test_db_barrow_king | **red** | 153 | 3.9 | 1 |

test_db_barrow_king:
```
  [FAIL] BF5 planted: a guard that stops nothing does not beat him, and the row would be red -- won true, { "blocked": 9, "guard_break": 2, "dodged": 2, "parried": 1, "hit": 2 }, boss 0%
  [FAIL] BK5 one who reads a fifth of the signs and stands behind his shield is beaten as often as not -- won 6 of 6
  [FAIL] BF6 planted: a king who strikes at a standing guard as at anybody is beaten by it nearly always -- won 6 of 6
SUMMARY: 32/35 PASS, 3 FAIL
```
