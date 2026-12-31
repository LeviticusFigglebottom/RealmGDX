# Result 1231_200522_dungeons-t30-p4_gt4 (part, 20:10 UTC, 2 to come)
- branch: claude/prod-dungeons-trial30-p4; run on b3b8bbb0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 3 pass, 0 not green; SCRIPT ERROR 0

taken by GT4: the four duel2 runs a to d, and test_db_barrow_king. test_db_barrow_refuge and test_db_barrow_e2e are free.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| duel2 a guard_up 0.2 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.2;react_jitter_s:0.1 --log=1 | PASS | 151 | 3.7 | 0 | - | b3b8bbb0 |
| duel2 b guard_up 0.35 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.35;react_jitter_s:0.1 | PASS | 154 | 3.7 | 0 | - | b3b8bbb0 |
| duel2 c guard_up 0.5 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.5;react_jitter_s:0.1 | PASS | 151 | 3.7 | 0 | - | b3b8bbb0 |

duel2 a guard_up 0.2, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 44 s king 0% hero 48% phase 2 kit 2 king's { "blocked": 10, "guard_break": 4, "hit": 4, "dodged": 1 } hurt by { "king:": 61.4, "king:heavy": 2.3, "barrow_skeleton_1": 28.3, "barrow_skeleton_2": 24.6, "king:sweep": 26.4 } n { "king:": 12, "king:heavy": 1, "barrow_skeleton_1": 5, "barrow_skeleton_2": 3, "king:sweep": 1 }
DUEL game out1n6 reader new seed 1: WON 40 s king 0% hero 64% phase 2 kit 1 king's { "blocked": 8, "guard_break": 1, "hit": 2, "dodged": 4 } hurt by { "king:": 42.5, "king:heavy": 2.1, "barrow_skeleton_1": 17.5, "barrow_skeleton_2": 19.8 } n { "king:": 9, "king:heavy": 1, "barrow_skeleton_1": 3, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 2: WON 39 s king 0% hero 90% phase 2 kit 2 king's { "blocked": 8, "dodged": 1, "guard_break": 3, "hit": 3, "parried": 2 } hurt by { "king:": 64.6, "barrow_skeleton_1": 17.8, "barrow_skeleton_2": 15.3, "king:heavy": 2.4 } n { "king:": 10, "barrow_skeleton_1": 3, "barrow_skeleton_2": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 3: WON 44 s king 0% hero 80% phase 2 kit 2 king's { "blocked": 9, "guard_break": 2, "hit": 3, "dodged": 2, "parried": 1 } hurt by { "king:": 41.7, "king:heavy": 34.6, "barrow_skeleton_1": 13.9, "barrow_skeleton_2": 20.4 } n { "king:": 9, "king:heavy": 3, "barrow_skeleton_1": 4, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 4: WON 43 s king 0% hero 75% phase 2 kit 2 king's { "blocked": 7, "dodged": 2, "guard_break": 2, "hit": 3, "parried": 2 } hurt by { "king:": 44.0, "barrow_skeleton_1": 20.0, "barrow_skeleton_2": 21.5, "king:heavy": 30.0 } n { "king:": 9, "barrow_skeleton_1": 4, "barrow_skeleton_2": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 5: WON 42 s king 0% hero 57% phase 2 kit 2 king's { "blocked": 7, "guard_break": 4, "hit": 4, "dodged": 1, "parried": 1 } hurt by { "king:": 76.0, "king:heavy": 2.3, "barrow_skeleton_1": 27.8, "barrow_skeleton_2": 27.3 } n { "king:": 10, "king:heavy": 1, "barrow_skeleton_1": 5, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 6: WON 53 s king 0% hero 17% phase 2 kit 5 king's { "blocked": 10, "guard_break": 4, "hit": 7, "dodged": 1 } hurt by { "king:": 119.1, "king:heavy": 37.4, "barrow_skeleton_1": 26.3, "barrow_skeleton_2": 51.2 } n { "king:": 13, "king:heavy": 4, "barrow_skeleton_1": 4, "barrow_skeleton_2": 8 }
DUEL game out1n6 reader new seed 8: WON 53 s king 0% hero 51% phase 2 kit 3 king's { "blocked": 11, "dodged": 3, "guard_break": 3, "hit": 4 } hurt by { "king:": 83.0, "barrow_skeleton_1": 37.9, "barrow_skeleton_2": 23.8, "king:heavy": 7.4, "barrow_skeleton_3": 8.0 } n { "king:": 12, "barrow_skeleton_1": 7, "barrow_skeleton_2": 3, "king:heavy": 3, "barrow_skeleton_3": 1 }
DUEL game out1n6 reader new seed 9: WON 39 s king 0% hero 88% phase 2 kit 2 king's { "blocked": 8, "dodged": 1, "hit": 3, "guard_break": 2, "parried": 2 } hurt by { "king:": 45.6, "barrow_skeleton_1": 13.9, "king:sweep": 22.8, "barrow_skeleton_2": 17.8, "king:heavy": 2.6 } n { "king:": 9, "barrow_skeleton_1": 4, "king:sweep": 1, "barrow_skeleton_2": 3, "king:heavy": 1 }
DUEL game out1n6 reader new seed 10: WON 42 s king 0% hero 69% phase 2 kit 1 king's { "blocked": 7, "guard_break": 2, "hit": 2, "parried": 2, "dodged": 1 } hurt by { "king:": 19.8, "king:heavy": 7.3, "barrow_skeleton_1": 15.8, "king:sweep": 23.5, "barrow_skeleton_2": 10.1 } n { "king:": 5, "king:heavy": 3, "barrow_skeleton_1": 5, "king:sweep": 1, "barrow_skeleton_2": 2 }
TABLE game out1n6 reader new won 10 of 10
```

duel2 b guard_up 0.35, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 44 s king 0% hero 49% phase 2 kit 2 king's { "blocked": 9, "guard_break": 4, "hit": 5, "dodged": 1 } hurt by { "king:": 98.1, "king:heavy": 7.4, "barrow_skeleton_1": 23.9, "barrow_skeleton_2": 12.0 } n { "king:": 11, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 1: WON 36 s king 0% hero 86% phase 2 kit 1 king's { "blocked": 9, "dodged": 4, "hit": 1 } hurt by { "king:": 31.0, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 9.6, "king:heavy": 2.5 } n { "king:": 9, "barrow_skeleton_1": 2, "barrow_skeleton_2": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 2: WON 45 s king 0% hero 71% phase 2 kit 2 king's { "blocked": 9, "dodged": 1, "guard_break": 3, "hit": 3, "parried": 2 } hurt by { "king:": 63.4, "barrow_skeleton_1": 17.8, "barrow_skeleton_2": 23.0, "king:heavy": 5.0, "barrow_skeleton_3": 10.0 } n { "king:": 10, "barrow_skeleton_1": 3, "barrow_skeleton_2": 3, "king:heavy": 2, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 3: WON 42 s king 0% hero 74% phase 2 kit 2 king's { "blocked": 8, "dodged": 2, "guard_break": 3, "hit": 3, "parried": 1 } hurt by { "king:": 59.1, "barrow_skeleton_1": 23.8, "king:heavy": 7.4, "barrow_skeleton_2": 26.4 } n { "king:": 8, "barrow_skeleton_1": 3, "king:heavy": 3, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 4: WON 42 s king 0% hero 80% phase 2 kit 2 king's { "blocked": 7, "dodged": 3, "hit": 4, "parried": 1 } hurt by { "king:": 51.9, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 9.8, "king:heavy": 32.6 } n { "king:": 9, "barrow_skeleton_1": 2, "barrow_skeleton_2": 5, "king:heavy": 2 }
DUEL game out1n6 reader new seed 5: WON 43 s king 0% hero 53% phase 2 kit 2 king's { "blocked": 8, "guard_break": 1, "hit": 4, "dodged": 1, "parried": 1 } hurt by { "king:": 42.2, "king:heavy": 34.7, "barrow_skeleton_1": 13.8, "king:sweep": 24.4, "barrow_skeleton_2": 22.4 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 4, "king:sweep": 1, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 6: WON 53 s king 0% hero 17% phase 2 kit 5 king's { "blocked": 10, "guard_break": 4, "hit": 7, "dodged": 1 } hurt by { "king:": 119.1, "king:heavy": 37.4, "barrow_skeleton_1": 26.3, "barrow_skeleton_2": 51.2 } n { "king:": 13, "king:heavy": 4, "barrow_skeleton_1": 4, "barrow_skeleton_2": 8 }
DUEL game out1n6 reader new seed 8: WON 41 s king 0% hero 47% phase 2 kit 1 king's { "blocked": 8, "dodged": 3, "hit": 2, "parried": 1 } hurt by { "king:": 29.8, "barrow_skeleton_1": 24.3, "barrow_skeleton_2": 15.7, "king:heavy": 29.3 } n { "king:": 9, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: WON 46 s king 0% hero 64% phase 2 kit 2 king's { "blocked": 10, "dodged": 2, "hit": 3, "parried": 1, "guard_break": 1 } hurt by { "king:": 49.9, "barrow_skeleton_1": 13.9, "king:sweep": 22.8, "barrow_skeleton_2": 10.2, "king:heavy": 5.0, "barrow_skeleton_3": 24.4 } n { "king:": 10, "barrow_skeleton_1": 4, "king:sweep": 1, "barrow_skeleton_2": 2, "king:heavy": 2, "barrow_skeleton_3": 3 }
DUEL game out1n6 reader new seed 10: WON 41 s king 0% hero 68% phase 2 kit 1 king's { "blocked": 9, "guard_break": 2, "hit": 2, "dodged": 3 } hurt by { "king:": 39.6, "king:heavy": 7.1, "barrow_skeleton_1": 11.8, "barrow_skeleton_2": 19.7 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 4 }
TABLE game out1n6 reader new won 10 of 10
```

duel2 c guard_up 0.5, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 38 s king 0% hero 71% phase 2 kit 2 king's { "blocked": 7, "dodged": 3, "hit": 3, "parried": 1 } hurt by { "king:": 65.3, "barrow_skeleton_1": 33.9, "barrow_skeleton_2": 17.7, "king:heavy": 2.4 } n { "king:": 9, "barrow_skeleton_1": 5, "barrow_skeleton_2": 3, "king:heavy": 1 }
DUEL game out1n6 reader new seed 1: WON 36 s king 0% hero 86% phase 2 kit 1 king's { "blocked": 9, "dodged": 4, "hit": 1 } hurt by { "king:": 31.0, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 9.6, "king:heavy": 2.5 } n { "king:": 9, "barrow_skeleton_1": 2, "barrow_skeleton_2": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 2: WON 37 s king 0% hero 57% phase 2 kit 1 king's { "blocked": 8, "dodged": 2, "guard_break": 2, "hit": 2, "parried": 1 } hurt by { "king:": 42.5, "barrow_skeleton_1": 17.8, "barrow_skeleton_2": 23.0, "king:heavy": 5.1 } n { "king:": 8, "barrow_skeleton_1": 3, "barrow_skeleton_2": 3, "king:heavy": 2 }
DUEL game out1n6 reader new seed 3: WON 34 s king 0% hero 46% phase 2 kit 0 king's { "blocked": 9, "dodged": 3, "parried": 1 } hurt by { "king:": 11.1, "barrow_skeleton_1": 23.7, "barrow_skeleton_2": 17.1, "king:heavy": 2.4 } n { "king:": 8, "barrow_skeleton_1": 3, "barrow_skeleton_2": 3, "king:heavy": 1 }
DUEL game out1n6 reader new seed 4: WON 41 s king 0% hero 83% phase 2 kit 2 king's { "blocked": 6, "dodged": 3, "hit": 4, "parried": 1 } hurt by { "king:": 51.9, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 9.8, "king:heavy": 30.0 } n { "king:": 9, "barrow_skeleton_1": 2, "barrow_skeleton_2": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 5: WON 43 s king 0% hero 53% phase 2 kit 2 king's { "blocked": 8, "guard_break": 1, "hit": 4, "dodged": 1, "parried": 1 } hurt by { "king:": 42.2, "king:heavy": 34.7, "barrow_skeleton_1": 13.8, "king:sweep": 24.4, "barrow_skeleton_2": 22.4 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 4, "king:sweep": 1, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 6: WON 44 s king 0% hero 52% phase 2 kit 1 king's { "blocked": 10, "guard_break": 3, "hit": 2, "dodged": 2, "parried": 1 } hurt by { "king:": 41.5, "king:heavy": 7.4, "barrow_skeleton_1": 26.3, "barrow_skeleton_2": 18.3 } n { "king:": 9, "king:heavy": 3, "barrow_skeleton_1": 4, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 8: WON 41 s king 0% hero 47% phase 2 kit 1 king's { "blocked": 8, "dodged": 3, "hit": 2, "parried": 1 } hurt by { "king:": 29.8, "barrow_skeleton_1": 24.3, "barrow_skeleton_2": 15.7, "king:heavy": 29.3 } n { "king:": 9, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: WON 38 s king 0% hero 69% phase 2 kit 1 king's { "blocked": 9, "dodged": 3, "hit": 2, "guard_break": 1 } hurt by { "king:": 48.4, "barrow_skeleton_1": 13.9, "barrow_skeleton_2": 9.5, "king:heavy": 4.8 } n { "king:": 9, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2, "king:heavy": 2 }
DUEL game out1n6 reader new seed 10: WON 40 s king 0% hero 58% phase 2 kit 1 king's { "blocked": 7, "dodged": 2, "guard_break": 3, "hit": 2, "parried": 2 } hurt by { "king:": 41.6, "barrow_skeleton_1": 25.5, "barrow_skeleton_2": 18.0, "king:heavy": 2.4 } n { "king:": 8, "barrow_skeleton_1": 4, "barrow_skeleton_2": 3, "king:heavy": 1 }
TABLE game out1n6 reader new won 10 of 10
```

To come: test_db_barrow_king, duel2 d guard_up 0.2 held 3
