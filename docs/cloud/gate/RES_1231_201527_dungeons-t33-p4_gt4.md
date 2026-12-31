# Result 1231_201527_dungeons-t33-p4_gt4 (FINAL)
- branch: claude/prod-dungeons-trial33-p4; run on 413ccf41; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 7 pass, 1 not green; SCRIPT ERROR 0

taken by GT4: all of it, the seven duel2 runs and test_db_barrow_king, on 413ccf41.

| run | won | different fights | hero left | king left | dodged | parried | blocked | hit | guard broken | lost to plain | heavy | sweep | his people |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 guard_up 0.2 | 8 of 10 | 10 | 36% | 3% | 13 | 10 | 82 | 43 | 35 | 810 | 100 | 455 | 477 |
| 2 guard_up 0.35 | 9 of 10 | 10 | 49% | 2% | 22 | 10 | 83 | 28 | 20 | 476 | 77 | 376 | 418 |
| 3 guard_up 0.5 | 10 of 10 | 10 | 60% | 0% | 31 | 8 | 87 | 17 | 8 | 329 | 37 | 213 | 337 |
| 4 guard_up 0.2 press 0.6 | 9 of 10 | 10 | 47% | 0% | 15 | 7 | 85 | 38 | 32 | 726 | 48 | 452 | 423 |
| 5 guard_up 0.2 press 0.2 | 10 of 10 | 10 | 63% | 0% | 9 | 15 | 63 | 21 | 12 | 370 | 77 | 190 | 380 |
| 6 dodge 0.35 one press | 5 of 10 | 10 | 25% | 6% | 62 | 0 | 0 | 60 | 0 | 760 | 231 | 139 | 875 |
| 7 plain_reader 0.35 | 6 of 10 | 10 | 18% | 6% | 19 | 18 | 18 | 74 | 0 | 995 | 399 | 94 | 801 |

Hero left and king left are the means of the ten fights; blows and lost health are the sums of the ten.

**test_db_barrow_king on 413ccf41: 33 of 35, two reds.** BK5 "reads a fifth of the signs behind his shield": won 5 of 6, as often as not is wanted (the ten duels of run 1 say 8 of 10; on b3b8bbb0 it was 6 of 6 and 10 of 10). BF5 (planted): the guard that stops nothing still beats him in one fight (8 blocked, 5 dodged, 4 hit, boss 0%), so this plant does not catch what it is there for. BF6 is green now: the king without the rule loses 6 of 6.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| duel2 1 guard_up 0.2 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.2;react_jitter_s:0.1 | PASS | 153 | 3.8 | 0 | - | 413ccf41 |
| duel2 2 guard_up 0.35 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.35;react_jitter_s:0.1 | PASS | 151 | 3.8 | 0 | - | 413ccf41 |
| duel2 3 guard_up 0.5 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.5;react_jitter_s:0.1 | PASS | 160 | 3.8 | 0 | - | 413ccf41 |
| duel2 4 guard_up 0.2 press 0.6 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.2;react_jitter_s:0.1 --shield=press_s:0.6 | PASS | 142 | 3.8 | 0 | - | 413ccf41 |
| duel2 5 guard_up 0.2 press 0.2 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.2;react_jitter_s:0.1 --shield=press_s:0.2 | PASS | 133 | 3.8 | 0 | - | 413ccf41 |
| duel2 6 dodge 0.35 one press | --games=out1n6 --readers=new --vary=1 --style=dodge --more=read_tell:0.35;react_jitter_s:0.1;one_press:1 | PASS | 148 | 3.8 | 0 | - | 413ccf41 |
| duel2 7 plain_reader 0.35 | --games=out1n6 --readers=new --vary=1 --style=plain_reader --more=read_tell:0.35;react_jitter_s:0.1 | PASS | 175 | 3.8 | 0 | - | 413ccf41 |
| test_db_barrow_king | - | RED (exit 1) | 332 | 3.9 | 0 | - | 413ccf41 |

duel2 1 guard_up 0.2, the lines asked for:
```
DUEL game out1n6 reader new seed 7: dead 45 s king 15% hero 0% phase 2 kit 5 king's { "blocked": 8, "guard_break": 4, "hit": 6, "dodged": 1, "downed": 1 } hurt by { "king:": 99.6, "king:sweep": 46.6, "king:heavy": 34.2, "barrow_skeleton_1": 69.7 } n { "king:": 12, "king:sweep": 4, "king:heavy": 3, "barrow_skeleton_1": 11 }
DUEL game out1n6 reader new seed 1: WON 47 s king 0% hero 47% phase 2 kit 3 king's { "blocked": 8, "guard_break": 2, "hit": 4, "dodged": 3, "parried": 3 } hurt by { "king:": 79.6, "king:sweep": 28.7, "king:heavy": 4.7, "barrow_skeleton_1": 17.5, "barrow_skeleton_2": 17.1, "barrow_skeleton_3": 16.1 } n { "king:": 10, "king:sweep": 2, "king:heavy": 2, "barrow_skeleton_1": 3, "barrow_skeleton_2": 3, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 2: WON 45 s king 0% hero 46% phase 2 kit 5 king's { "blocked": 11, "dodged": 1, "guard_break": 5, "hit": 4 } hurt by { "king:": 83.0, "barrow_skeleton_1": 17.8, "king:sweep": 59.9, "barrow_skeleton_2": 18.3, "king:heavy": 7.5, "barrow_skeleton_3": 18.0 } n { "king:": 12, "barrow_skeleton_1": 3, "king:sweep": 4, "barrow_skeleton_2": 3, "king:heavy": 3, "barrow_skeleton_3": 3 }
DUEL game out1n6 reader new seed 3: dead 46 s king 18% hero 0% phase 2 kit 5 king's { "blocked": 8, "guard_break": 5, "hit": 7, "dodged": 1, "parried": 1 } hurt by { "king:": 118.2, "king:sweep": 54.9, "king:heavy": 31.8, "barrow_skeleton_1": 17.4, "barrow_skeleton_2": 9.7, "barrow_skeleton_3": 18.0 } n { "king:": 13, "king:sweep": 4, "king:heavy": 2, "barrow_skeleton_1": 3, "barrow_skeleton_2": 2, "barrow_skeleton_3": 3 }
DUEL game out1n6 reader new seed 4: WON 36 s king 0% hero 51% phase 2 kit 2 king's { "blocked": 7, "dodged": 2, "guard_break": 2, "hit": 4 } hurt by { "king:": 68.3, "barrow_skeleton_1": 29.4, "king:sweep": 29.4, "barrow_skeleton_2": 10.1, "king:heavy": 2.6 } n { "king:": 10, "barrow_skeleton_1": 6, "king:sweep": 2, "barrow_skeleton_2": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 5: WON 34 s king 0% hero 53% phase 2 kit 1 king's { "blocked": 7, "guard_break": 2, "hit": 2, "dodged": 2, "parried": 1 } hurt by { "king:": 39.3, "king:sweep": 25.1, "king:heavy": 4.9, "barrow_skeleton_1": 11.7, "barrow_skeleton_2": 11.4 } n { "king:": 7, "king:sweep": 2, "king:heavy": 2, "barrow_skeleton_1": 3, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 6: WON 38 s king 0% hero 58% phase 2 kit 3 king's { "blocked": 7, "guard_break": 3, "hit": 4, "dodged": 1, "parried": 1 } hurt by { "king:": 77.9, "king:sweep": 40.9, "king:heavy": 4.8, "barrow_skeleton_1": 19.5, "barrow_skeleton_2": 9.8 } n { "king:": 9, "king:sweep": 3, "king:heavy": 2, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 8: WON 37 s king 0% hero 61% phase 2 kit 2 king's { "blocked": 9, "dodged": 1, "guard_break": 3, "parried": 2, "hit": 2 } hurt by { "king:": 48.0, "barrow_skeleton_1": 18.2, "king:sweep": 42.8, "barrow_skeleton_2": 18.3, "king:heavy": 2.4 } n { "king:": 10, "barrow_skeleton_1": 3, "king:sweep": 3, "barrow_skeleton_2": 3, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: WON 44 s king 0% hero 34% phase 2 kit 5 king's { "blocked": 9, "dodged": 1, "guard_break": 4, "hit": 5, "parried": 1 } hurt by { "king:": 102.0, "barrow_skeleton_1": 19.9, "king:sweep": 56.1, "barrow_skeleton_2": 35.9, "king:heavy": 2.5 } n { "king:": 13, "barrow_skeleton_1": 4, "king:sweep": 4, "barrow_skeleton_2": 6, "king:heavy": 1 }
DUEL game out1n6 reader new seed 10: WON 39 s king 0% hero 8% phase 2 kit 5 king's { "blocked": 8, "guard_break": 5, "hit": 5, "parried": 1 } hurt by { "king:": 94.0, "king:sweep": 71.0, "king:heavy": 4.8, "barrow_skeleton_1": 73.3 } n { "king:": 11, "king:sweep": 5, "king:heavy": 2, "barrow_skeleton_1": 10 }
TABLE game out1n6 reader new won 8 of 10
```

duel2 2 guard_up 0.35, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 33 s king 0% hero 47% phase 2 kit 1 king's { "blocked": 7, "guard_break": 2, "hit": 2, "dodged": 2, "parried": 1 } hurt by { "king:": 39.8, "king:sweep": 26.8, "king:heavy": 4.8, "barrow_skeleton_1": 15.4, "barrow_skeleton_2": 11.4 } n { "king:": 7, "king:sweep": 2, "king:heavy": 2, "barrow_skeleton_1": 2, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 1: WON 32 s king 0% hero 57% phase 2 kit 0 king's { "blocked": 8, "dodged": 4, "parried": 1 } hurt by { "king:": 8.1, "barrow_skeleton_1": 15.4, "king:heavy": 5.0, "barrow_skeleton_2": 15.6 } n { "king:": 6, "barrow_skeleton_1": 2, "king:heavy": 2, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 2: WON 45 s king 0% hero 46% phase 2 kit 5 king's { "blocked": 11, "dodged": 1, "guard_break": 5, "hit": 4 } hurt by { "king:": 83.0, "barrow_skeleton_1": 17.8, "king:sweep": 59.9, "barrow_skeleton_2": 18.3, "king:heavy": 7.5, "barrow_skeleton_3": 18.0 } n { "king:": 12, "barrow_skeleton_1": 3, "king:sweep": 4, "barrow_skeleton_2": 3, "king:heavy": 3, "barrow_skeleton_3": 3 }
DUEL game out1n6 reader new seed 3: WON 46 s king 0% hero 21% phase 2 kit 5 king's { "blocked": 10, "dodged": 4, "guard_break": 3, "hit": 4 } hurt by { "king:": 70.6, "barrow_skeleton_1": 97.7, "king:sweep": 28.4, "king:heavy": 32.6 } n { "king:": 12, "barrow_skeleton_1": 13, "king:sweep": 2, "king:heavy": 2 }
DUEL game out1n6 reader new seed 4: WON 36 s king 0% hero 79% phase 2 kit 1 king's { "blocked": 8, "dodged": 3, "parried": 2, "hit": 1 } hurt by { "king:": 8.0, "barrow_skeleton_1": 15.4, "king:heavy": 5.0, "barrow_skeleton_2": 12.2, "king:sweep": 26.1 } n { "king:": 6, "barrow_skeleton_1": 2, "king:heavy": 2, "barrow_skeleton_2": 3, "king:sweep": 1 }
DUEL game out1n6 reader new seed 5: WON 34 s king 0% hero 53% phase 2 kit 1 king's { "blocked": 7, "guard_break": 2, "hit": 2, "dodged": 2, "parried": 1 } hurt by { "king:": 39.3, "king:sweep": 25.1, "king:heavy": 4.9, "barrow_skeleton_1": 11.7, "barrow_skeleton_2": 11.4 } n { "king:": 7, "king:sweep": 2, "king:heavy": 2, "barrow_skeleton_1": 3, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 6: WON 40 s king 0% hero 59% phase 2 kit 3 king's { "blocked": 8, "guard_break": 2, "hit": 4, "dodged": 1, "parried": 2 } hurt by { "king:": 40.0, "king:sweep": 77.8, "king:heavy": 4.8, "barrow_skeleton_1": 19.5, "barrow_skeleton_2": 9.7 } n { "king:": 8, "king:sweep": 4, "king:heavy": 2, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 8: WON 30 s king 0% hero 55% phase 2 kit 1 king's { "blocked": 8, "dodged": 3, "hit": 2, "guard_break": 1 } hurt by { "king:": 46.6, "barrow_skeleton_1": 19.9, "king:sweep": 16.3, "barrow_skeleton_2": 7.7 } n { "king:": 10, "barrow_skeleton_1": 4, "king:sweep": 1, "barrow_skeleton_2": 1 }
DUEL game out1n6 reader new seed 9: WON 37 s king 0% hero 71% phase 2 kit 2 king's { "blocked": 8, "dodged": 2, "guard_break": 1, "hit": 3, "parried": 2 } hurt by { "king:": 61.5, "barrow_skeleton_1": 19.9, "king:sweep": 13.4, "king:heavy": 5.0, "barrow_skeleton_2": 19.7 } n { "king:": 9, "barrow_skeleton_1": 4, "king:sweep": 1, "king:heavy": 2, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 10: dead 45 s king 16% hero 0% phase 2 kit 5 king's { "blocked": 8, "guard_break": 4, "hit": 6, "parried": 1, "downed": 1 } hurt by { "king:": 78.6, "king:sweep": 102.5, "king:heavy": 7.3, "barrow_skeleton_1": 35.5, "barrow_skeleton_2": 26.3 } n { "king:": 10, "king:sweep": 6, "king:heavy": 3, "barrow_skeleton_1": 6, "barrow_skeleton_2": 4 }
TABLE game out1n6 reader new won 9 of 10
```

duel2 3 guard_up 0.5, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 36 s king 0% hero 48% phase 2 kit 0 king's { "blocked": 9, "dodged": 5, "parried": 1 } hurt by { "king:": 13.1, "barrow_skeleton_1": 20.1, "barrow_skeleton_2": 19.6 } n { "king:": 9, "barrow_skeleton_1": 4, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 1: WON 33 s king 0% hero 56% phase 2 kit 0 king's { "blocked": 8, "dodged": 4, "parried": 1 } hurt by { "king:": 8.1, "barrow_skeleton_1": 15.4, "king:heavy": 4.9, "barrow_skeleton_2": 16.0 } n { "king:": 6, "barrow_skeleton_1": 2, "king:heavy": 2, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 2: WON 37 s king 0% hero 51% phase 2 kit 2 king's { "blocked": 10, "dodged": 2, "guard_break": 2, "hit": 3 } hurt by { "king:": 45.4, "barrow_skeleton_1": 17.8, "king:sweep": 53.5, "barrow_skeleton_2": 18.3, "king:heavy": 4.8 } n { "king:": 10, "barrow_skeleton_1": 3, "king:sweep": 3, "barrow_skeleton_2": 3, "king:heavy": 2 }
DUEL game out1n6 reader new seed 3: WON 33 s king 0% hero 69% phase 2 kit 1 king's { "blocked": 9, "dodged": 4, "hit": 1 } hurt by { "king:": 31.2, "barrow_skeleton_1": 23.7, "barrow_skeleton_2": 19.6, "king:heavy": 2.5 } n { "king:": 9, "barrow_skeleton_1": 3, "barrow_skeleton_2": 4, "king:heavy": 1 }
DUEL game out1n6 reader new seed 4: WON 36 s king 0% hero 79% phase 2 kit 1 king's { "blocked": 8, "dodged": 3, "parried": 2, "hit": 1 } hurt by { "king:": 8.0, "barrow_skeleton_1": 15.4, "king:heavy": 5.0, "barrow_skeleton_2": 12.2, "king:sweep": 26.1 } n { "king:": 6, "barrow_skeleton_1": 2, "king:heavy": 2, "barrow_skeleton_2": 3, "king:sweep": 1 }
DUEL game out1n6 reader new seed 5: WON 34 s king 0% hero 53% phase 2 kit 1 king's { "blocked": 7, "guard_break": 2, "hit": 2, "dodged": 2, "parried": 1 } hurt by { "king:": 39.3, "king:sweep": 25.1, "king:heavy": 4.9, "barrow_skeleton_1": 11.7, "barrow_skeleton_2": 11.4 } n { "king:": 7, "king:sweep": 2, "king:heavy": 2, "barrow_skeleton_1": 3, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 6: WON 40 s king 0% hero 59% phase 2 kit 3 king's { "blocked": 8, "guard_break": 2, "hit": 4, "dodged": 1, "parried": 2 } hurt by { "king:": 40.0, "king:sweep": 77.8, "king:heavy": 4.8, "barrow_skeleton_1": 19.5, "barrow_skeleton_2": 9.7 } n { "king:": 8, "king:sweep": 4, "king:heavy": 2, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 8: WON 34 s king 0% hero 65% phase 2 kit 1 king's { "blocked": 9, "dodged": 4, "hit": 2 } hurt by { "king:": 48.2, "barrow_skeleton_1": 19.9, "barrow_skeleton_2": 9.7, "king:heavy": 2.5 } n { "king:": 10, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: WON 33 s king 0% hero 74% phase 2 kit 1 king's { "blocked": 9, "dodged": 4, "hit": 1 } hurt by { "king:": 31.1, "barrow_skeleton_1": 17.9, "barrow_skeleton_2": 19.6, "king:heavy": 2.5 } n { "king:": 9, "barrow_skeleton_1": 3, "barrow_skeleton_2": 4, "king:heavy": 1 }
DUEL game out1n6 reader new seed 10: WON 40 s king 0% hero 51% phase 2 kit 2 king's { "blocked": 10, "dodged": 2, "guard_break": 2, "hit": 3, "parried": 1 } hurt by { "king:": 65.0, "barrow_skeleton_1": 29.6, "king:sweep": 30.7, "king:heavy": 5.1, "barrow_skeleton_2": 9.6 } n { "king:": 11, "barrow_skeleton_1": 6, "king:sweep": 2, "king:heavy": 2, "barrow_skeleton_2": 2 }
TABLE game out1n6 reader new won 10 of 10
```

duel2 4 guard_up 0.2 press 0.6, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 35 s king 0% hero 56% phase 2 kit 3 king's { "blocked": 7, "guard_break": 3, "hit": 3, "dodged": 1, "parried": 1 } hurt by { "king:": 58.7, "king:sweep": 41.8, "king:heavy": 4.7, "barrow_skeleton_1": 49.5 } n { "king:": 8, "king:sweep": 3, "king:heavy": 2, "barrow_skeleton_1": 7 }
DUEL game out1n6 reader new seed 1: WON 40 s king 0% hero 53% phase 2 kit 1 king's { "blocked": 10, "guard_break": 1, "hit": 2, "dodged": 4 } hurt by { "king:": 45.9, "king:sweep": 12.3, "king:heavy": 2.1, "barrow_skeleton_1": 17.5, "barrow_skeleton_2": 15.3 } n { "king:": 11, "king:sweep": 1, "king:heavy": 1, "barrow_skeleton_1": 3, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 2: WON 38 s king 0% hero 77% phase 2 kit 2 king's { "blocked": 9, "dodged": 3, "guard_break": 2, "hit": 2 } hurt by { "king:": 43.8, "barrow_skeleton_1": 17.8, "king:sweep": 28.3, "barrow_skeleton_2": 18.2, "king:heavy": 4.9 } n { "king:": 9, "barrow_skeleton_1": 3, "king:sweep": 2, "barrow_skeleton_2": 3, "king:heavy": 2 }
DUEL game out1n6 reader new seed 3: WON 51 s king 0% hero 30% phase 2 kit 5 king's { "blocked": 10, "guard_break": 6, "hit": 6, "dodged": 1, "parried": 1 } hurt by { "king:": 106.0, "king:sweep": 86.5, "king:heavy": 4.6, "barrow_skeleton_1": 17.4, "barrow_skeleton_2": 2.0, "barrow_skeleton_3": 4.0 } n { "king:": 14, "king:sweep": 6, "king:heavy": 2, "barrow_skeleton_1": 3, "barrow_skeleton_2": 1, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 4: WON 35 s king 0% hero 60% phase 2 kit 2 king's { "blocked": 6, "dodged": 2, "guard_break": 2, "hit": 4 } hurt by { "king:": 68.3, "barrow_skeleton_1": 29.4, "king:sweep": 29.4, "barrow_skeleton_2": 3.8 } n { "king:": 10, "barrow_skeleton_1": 6, "king:sweep": 2, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 5: WON 38 s king 0% hero 58% phase 2 kit 2 king's { "blocked": 7, "guard_break": 2, "hit": 4, "dodged": 1, "parried": 1 } hurt by { "king:": 59.4, "king:sweep": 25.1, "king:heavy": 14.8, "barrow_skeleton_1": 11.7, "barrow_skeleton_2": 21.4 } n { "king:": 8, "king:sweep": 2, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 6: WON 48 s king 0% hero 43% phase 2 kit 5 king's { "blocked": 10, "guard_break": 4, "hit": 5, "dodged": 1, "parried": 1 } hurt by { "king:": 88.2, "king:sweep": 57.4, "king:heavy": 7.1, "barrow_skeleton_1": 19.5, "barrow_skeleton_2": 35.3 } n { "king:": 12, "king:sweep": 4, "king:heavy": 3, "barrow_skeleton_1": 4, "barrow_skeleton_2": 6 }
DUEL game out1n6 reader new seed 8: WON 39 s king 0% hero 60% phase 2 kit 2 king's { "blocked": 9, "dodged": 1, "guard_break": 3, "parried": 2, "hit": 2 } hurt by { "king:": 48.0, "barrow_skeleton_1": 18.2, "king:sweep": 42.8, "barrow_skeleton_2": 17.2, "king:heavy": 2.4, "barrow_skeleton_3": 2.0 } n { "king:": 10, "barrow_skeleton_1": 3, "king:sweep": 3, "barrow_skeleton_2": 3, "king:heavy": 1, "barrow_skeleton_3": 1 }
DUEL game out1n6 reader new seed 9: WON 46 s king 0% hero 35% phase 2 kit 5 king's { "blocked": 9, "dodged": 1, "guard_break": 4, "hit": 5, "parried": 1 } hurt by { "king:": 102.0, "barrow_skeleton_1": 19.9, "king:sweep": 56.1, "barrow_skeleton_2": 35.3, "king:heavy": 2.5 } n { "king:": 13, "barrow_skeleton_1": 4, "king:sweep": 4, "barrow_skeleton_2": 6, "king:heavy": 1 }
DUEL game out1n6 reader new seed 10: dead 40 s king 5% hero 0% phase 2 kit 5 king's { "blocked": 8, "guard_break": 5, "hit": 5, "downed": 1 } hurt by { "king:": 105.7, "king:sweep": 72.4, "king:heavy": 4.8, "barrow_skeleton_1": 67.2 } n { "king:": 12, "king:sweep": 5, "king:heavy": 2, "barrow_skeleton_1": 10 }
TABLE game out1n6 reader new won 9 of 10
```

duel2 5 guard_up 0.2 press 0.2, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 23 s king 0% hero 57% phase 2 kit 0 king's { "blocked": 5, "parried": 1, "guard_break": 1, "hit": 1, "dodged": 1 } hurt by { "king:": 23.2, "barrow_skeleton_1": 17.8, "king:heavy": 2.4 } n { "king:": 5, "barrow_skeleton_1": 3, "king:heavy": 1 }
DUEL game out1n6 reader new seed 1: WON 37 s king 0% hero 52% phase 2 kit 5 king's { "blocked": 9, "guard_break": 2, "hit": 5, "dodged": 1 } hurt by { "king:": 80.4, "king:sweep": 53.1, "barrow_skeleton_1": 59.6, "king:heavy": 5.1 } n { "king:": 11, "king:sweep": 3, "barrow_skeleton_1": 9, "king:heavy": 2 }
DUEL game out1n6 reader new seed 2: WON 38 s king 0% hero 49% phase 2 kit 4 king's { "blocked": 7, "dodged": 1, "guard_break": 2, "hit": 4, "parried": 1 } hurt by { "king:": 60.3, "barrow_skeleton_1": 42.7, "king:heavy": 5.0, "king:sweep": 53.6, "barrow_skeleton_2": 19.6 } n { "king:": 8, "barrow_skeleton_1": 6, "king:heavy": 2, "king:sweep": 3, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 3: WON 27 s king 0% hero 48% phase 2 kit 1 king's { "blocked": 4, "parried": 2, "guard_break": 1, "hit": 2 } hurt by { "king:": 40.3, "barrow_skeleton_1": 54.8, "king:heavy": 2.4 } n { "king:": 5, "barrow_skeleton_1": 7, "king:heavy": 1 }
DUEL game out1n6 reader new seed 4: WON 33 s king 0% hero 56% phase 2 kit 2 king's { "blocked": 7, "dodged": 1, "guard_break": 2, "hit": 3, "parried": 1 } hurt by { "king:": 62.5, "barrow_skeleton_1": 31.3, "king:heavy": 5.1, "king:sweep": 27.7, "barrow_skeleton_2": 8.3 } n { "king:": 8, "barrow_skeleton_1": 4, "king:heavy": 2, "king:sweep": 2, "barrow_skeleton_2": 1 }
DUEL game out1n6 reader new seed 5: WON 34 s king 0% hero 70% phase 2 kit 1 king's { "blocked": 7, "parried": 2, "dodged": 2, "hit": 1 } hurt by { "king:": 7.3, "king:heavy": 34.7, "barrow_skeleton_1": 11.8, "barrow_skeleton_2": 22.1 } n { "king:": 5, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 6: WON 33 s king 0% hero 80% phase 2 kit 2 king's { "blocked": 8, "parried": 1, "guard_break": 2, "hit": 2, "dodged": 1 } hurt by { "king:": 43.9, "king:heavy": 9.6, "barrow_skeleton_1": 11.7, "king:sweep": 30.0, "barrow_skeleton_2": 15.5 } n { "king:": 6, "king:heavy": 4, "barrow_skeleton_1": 3, "king:sweep": 2, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 8: WON 22 s king 0% hero 78% phase 2 kit 0 king's { "blocked": 3, "parried": 3, "guard_break": 1 } hurt by { "king:": 4.1, "barrow_skeleton_1": 18.2 } n { "king:": 3, "barrow_skeleton_1": 3 }
DUEL game out1n6 reader new seed 9: WON 31 s king 0% hero 65% phase 2 kit 1 king's { "blocked": 7, "parried": 2, "dodged": 1, "hit": 2 } hurt by { "king:": 25.1, "king:heavy": 7.2, "barrow_skeleton_1": 23.2, "king:sweep": 25.5 } n { "king:": 5, "king:heavy": 3, "barrow_skeleton_1": 3, "king:sweep": 1 }
DUEL game out1n6 reader new seed 10: WON 30 s king 0% hero 74% phase 2 kit 1 king's { "blocked": 6, "parried": 2, "guard_break": 1, "hit": 1, "dodged": 1 } hurt by { "king:": 22.9, "barrow_skeleton_1": 23.7, "king:heavy": 5.1, "barrow_skeleton_2": 19.7 } n { "king:": 5, "barrow_skeleton_1": 3, "king:heavy": 2, "barrow_skeleton_2": 4 }
TABLE game out1n6 reader new won 10 of 10
```

duel2 6 dodge 0.35 one press, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 41 s king 0% hero 58% phase 2 kit 3 king's { "hit": 4, "dodged": 7 } hurt by { "king:": 45.4, "king:heavy": 27.9, "barrow_skeleton_1": 79.6 } n { "king:": 3, "king:heavy": 1, "barrow_skeleton_1": 10 }
DUEL game out1n6 reader new seed 1: WON 39 s king 0% hero 55% phase 2 kit 2 king's { "hit": 5, "dodged": 7 } hurt by { "king:": 62.1, "barrow_skeleton_1": 48.6, "king:sweep": 24.4 } n { "king:": 4, "barrow_skeleton_1": 6, "king:sweep": 1 }
DUEL game out1n6 reader new seed 2: dead 48 s king 24% hero 0% phase 2 kit 5 king's { "hit": 7, "dodged": 7, "downed": 1 } hurt by { "king:": 82.1, "barrow_skeleton_1": 112.4, "king:sweep": 22.4, "king:heavy": 33.1 } n { "king:": 5, "barrow_skeleton_1": 14, "king:sweep": 1, "king:heavy": 2 }
DUEL game out1n6 reader new seed 3: WON 40 s king 0% hero 47% phase 2 kit 3 king's { "dodged": 8, "hit": 5 } hurt by { "king:": 91.6, "barrow_skeleton_1": 72.3 } n { "king:": 5, "barrow_skeleton_1": 9 }
DUEL game out1n6 reader new seed 4: WON 34 s king 0% hero 51% phase 2 kit 1 king's { "dodged": 6, "hit": 4 } hurt by { "king:": 62.3, "barrow_skeleton_1": 32.0 } n { "king:": 4, "barrow_skeleton_1": 4 }
DUEL game out1n6 reader new seed 5: WON 41 s king 0% hero 43% phase 2 kit 5 king's { "dodged": 5, "hit": 7 } hurt by { "king:heavy": 26.0, "king:": 85.3, "barrow_skeleton_1": 72.4, "king:sweep": 23.5 } n { "king:heavy": 1, "king:": 5, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n6 reader new seed 6: dead 48 s king 4% hero 0% phase 2 kit 5 king's { "hit": 7, "dodged": 5 } hurt by { "king:": 98.9, "king:heavy": 27.3, "barrow_skeleton_1": 123.8 } n { "king:": 6, "king:heavy": 1, "barrow_skeleton_1": 16 }
DUEL game out1n6 reader new seed 8: dead 53 s king 1% hero 0% phase 2 kit 5 king's { "hit": 6, "dodged": 8 } hurt by { "king:": 68.9, "barrow_skeleton_1": 129.0, "king:sweep": 22.4, "king:heavy": 30.0 } n { "king:": 4, "barrow_skeleton_1": 17, "king:sweep": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: dead 36 s king 23% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 4 } hurt by { "king:": 81.3, "king:heavy": 60.0, "barrow_skeleton_1": 86.5, "king:sweep": 22.4 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 11, "king:sweep": 1 }
DUEL game out1n6 reader new seed 10: dead 48 s king 8% hero 0% phase 2 kit 5 king's { "hit": 7, "dodged": 5 } hurt by { "king:": 81.7, "king:heavy": 26.8, "barrow_skeleton_1": 118.0, "king:sweep": 23.5 } n { "king:": 5, "king:heavy": 1, "barrow_skeleton_1": 15, "king:sweep": 1 }
TABLE game out1n6 reader new won 5 of 10
```

duel2 7 plain_reader 0.35, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 48 s king 0% hero 12% phase 2 kit 5 king's { "hit": 8, "dodged": 4, "blocked": 3 } hurt by { "king:": 100.7, "king:heavy": 33.7, "barrow_skeleton_1": 16.7, "king:sweep": 22.9, "barrow_skeleton_2": 64.6 } n { "king:": 7, "king:heavy": 3, "barrow_skeleton_1": 2, "king:sweep": 1, "barrow_skeleton_2": 8 }
DUEL game out1n6 reader new seed 1: dead 40 s king 19% hero 0% phase 2 kit 5 king's { "hit": 10, "blocked": 1, "dodged": 3, "downed": 1 } hurt by { "king:": 148.6, "king:heavy": 43.6, "barrow_skeleton_1": 23.7, "barrow_skeleton_2": 34.1 } n { "king:": 9, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 2: dead 47 s king 1% hero 0% phase 2 kit 5 king's { "hit": 8, "parried": 2, "blocked": 2, "dodged": 1 } hurt by { "king:": 120.6, "king:heavy": 34.8, "barrow_skeleton_1": 94.5 } n { "king:": 7, "king:heavy": 3, "barrow_skeleton_1": 12 }
DUEL game out1n6 reader new seed 3: dead 45 s king 21% hero 0% phase 2 kit 5 king's { "parried": 3, "hit": 6, "blocked": 1, "downed": 1 } hurt by { "king:": 81.5, "king:heavy": 32.1, "barrow_skeleton_1": 112.6, "king:sweep": 23.6 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 14, "king:sweep": 1 }
DUEL game out1n6 reader new seed 4: WON 38 s king 0% hero 50% phase 2 kit 5 king's { "parried": 2, "hit": 6, "blocked": 1, "dodged": 3 } hurt by { "king:": 86.2, "king:heavy": 32.2, "barrow_skeleton_1": 82.1 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 10 }
DUEL game out1n6 reader new seed 5: WON 36 s king 0% hero 45% phase 2 kit 3 king's { "parried": 2, "hit": 7, "blocked": 2, "missed": 1 } hurt by { "king:": 104.5, "king:heavy": 4.7, "barrow_skeleton_1": 24.3, "king:sweep": 24.4, "barrow_skeleton_2": 8.0 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 3, "king:sweep": 1, "barrow_skeleton_2": 1 }
DUEL game out1n6 reader new seed 6: WON 53 s king 0% hero 22% phase 2 kit 5 king's { "hit": 6, "dodged": 3, "parried": 2, "blocked": 1 } hurt by { "king:": 77.4, "king:heavy": 29.7, "barrow_skeleton_1": 121.7 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 16 }
DUEL game out1n6 reader new seed 8: dead 46 s king 15% hero 0% phase 2 kit 5 king's { "hit": 8, "parried": 2, "blocked": 2, "dodged": 1 } hurt by { "king:": 85.0, "king:heavy": 62.1, "king:sweep": 22.8, "barrow_skeleton_1": 80.1 } n { "king:": 6, "king:heavy": 3, "king:sweep": 1, "barrow_skeleton_1": 10 }
DUEL game out1n6 reader new seed 9: WON 44 s king 0% hero 24% phase 2 kit 5 king's { "hit": 7, "blocked": 4, "dodged": 2, "parried": 3 } hurt by { "king:": 106.2, "king:heavy": 37.3, "barrow_skeleton_1": 82.5 } n { "king:": 7, "king:heavy": 4, "barrow_skeleton_1": 11 }
DUEL game out1n6 reader new seed 10: WON 44 s king 0% hero 22% phase 2 kit 5 king's { "hit": 8, "parried": 2, "missed": 1, "dodged": 2, "blocked": 1 } hurt by { "king:": 84.0, "king:heavy": 89.0, "barrow_skeleton_1": 8.2, "barrow_skeleton_2": 47.9 } n { "king:": 5, "king:heavy": 4, "barrow_skeleton_1": 1, "barrow_skeleton_2": 6 }
TABLE game out1n6 reader new won 6 of 10
```

test_db_barrow_king, the failing lines:
```
  [FAIL] BF5 planted: a guard that stops nothing does not beat him, and the row would be red -- won true, { "blocked": 8, "dodged": 5, "hit": 4 }, boss 0%
  [FAIL] BK5 one who reads a fifth of the signs and stands behind his shield is beaten as often as not -- won 5 of 6
SUMMARY: 33/35 PASS, 2 FAIL
```

test_db_barrow_king, the lines asked for:
```
  [PASS] BK1 his seat in 5 places: open floor of the last room, off the ways in; his book a room before (["10 m across, 100% floor", "10 m across, 100% floor", "10 m across, 100% floor", "10 m across, 100% floor", "10 m across, 100% floor"]) -- []
  [PASS] BK2 the barrow king, by name, his row's three phases, no false strokes here -- Beornoth Under-Lord
  [PASS] BK2 he has the weight of the first tier -- health 330, blow 15
  [PASS] BK2 the session knows the same place by its site id, and nobody else's -- {  }
  [PASS] BK2 where his name is spoken takes the key from neither the stone nor the chest (planted: at his seat it would) -- 2.7 m from his seat
  [PASS] BF4 planted: without his row nobody stands there (BK2 would name it)
  [PASS] BK3 the faction's save is the same with him as without -- 9 bodies, 8 in the save
  [PASS] BK3 a state saved before he was there is taken, and he sits there
  [PASS] BF2 planted: counted into the faction, an older save would be refused
  [PASS] BK4 with a hero at his door he keeps his seat -- { &"engaged": false, &"seated": true, &"awake": false, &"went": 0.0, &"held": 0, &"house": 3, &"lines": [] }
  [PASS] BK4 when he comes in the king rises and says so -- ["Beornoth Under-Lord rises from the high seat, the grave-gold still on his brow. \"Who comes to my hall unbidden?\""]
  [PASS] BK4 the dead of his hall draw back: he meets the king alone -- 3 of 3
  [PASS] BF3 planted: one who keeps no seat is up with nobody in his hall -- { &"engaged": false, &"seated": false, &"awake": true, &"went": 7.83164262771606, &"held": 0, &"house": 3, &"lines": [] }
  [PASS] BK4 he calls: one of his people comes, and when that one has fallen the next steps out some seconds later -- { &"first": 1, "waiting": 2, "after_fall": 0, "soon": 0, "later": 1 }
  [PASS] BF6 planted: with no number to hold them they all come at once -- { &"first": 3, "waiting": 0, "after_fall": 2, "soon": 2, "later": 2 }
  [PASS] BK5 beaten by one whose answer is the parry: 20 s, 100% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 6 }, flanged_mace
  [PASS] BK5 beaten by one whose answer is the dodge: 42 s, 74% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "dodged": 15, "blocked": 1 }, flanged_mace
  [PASS] BK5 beaten by one whose answer is the guard: 43 s, 75% of his health left, 2 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "blocked": 9, "dodged": 5, "hit": 2, "parried": 1 }, flanged_mace
  [PASS] BK5 of his people never more than one fights at a time, though bones nobody broke get up again -- [1, 1, 1]
  [PASS] BK5 and by one who raises his guard only at the sign, half a second after it: 22 s, no more blocks than parries -- { "parried": 3, "blocked": 3, "guard_break": 1, "hit": 1 }
  [FAIL] BF5 planted: a guard that stops nothing does not beat him, and the row would be red -- won true, { "blocked": 8, "dodged": 5, "hit": 4 }, boss 0%
  [FAIL] BK5 one who reads a fifth of the signs and stands behind his shield is beaten as often as not -- won 5 of 6
  [PASS] BF6 planted: a king who strikes at a standing guard as at anybody is beaten by it nearly always -- won 6 of 6
  [PASS] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath", "tell_sweep"]
  [PASS] BF5 planted: a dodger who mostly parried is not one
  [PASS] BK5 one who reads nothing and never raises his guard falls to him in 19 s -- boss at 34%
  [PASS] BF1 planted: with blows that weigh nothing the stranger stands
  [PASS] BK6 his fall is saved; the place is not called cleared for it -- ["0/hero_room/draugr"]
  [PASS] BK6 with him fall the dead of his hall, for good -- 3
  [PASS] BK6 his hoard is the slayer's -- 2 things more
  [PASS] BK6 his name is in the deed history -- Beornoth Under-Lord
  [PASS] BK6 one thing of his lies there to be taken -- The oath-ring of Beornoth Under-Lord
  [PASS] BK6 after save and load the hall is without him, and his thing still lies there -- ["trophy"]
  [PASS] BK6 the key takes it, once -- [@interact] Take the oath-ring of Beornoth Under-Lord
  [PASS] BK6 a save with no row for the place finds him on his seat
SUMMARY: 33/35 PASS, 2 FAIL
```
