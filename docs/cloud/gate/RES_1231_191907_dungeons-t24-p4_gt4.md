# Result 1231_191907_dungeons-t24-p4_gt4 (final)
- branch: claude/prod-dungeons-trial24-p4; run on 3320c592; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 7 pass, 0 not green; SCRIPT ERROR 0

taken by GT4: the measurement (six duel2 runs) and test_db_bosses_unit. test_db_barrow_king: not begun, dropped; dungeons-t27 (GT3) takes its place.

| run (3320c592, out1n6, --vary=1) | won | different fights of 10 |
|---|---|---|
| dodge 0.5 | 10 of 10 | 10 |
| guard_up 0.2 | 10 of 10 | 10 |
| guard_up 0.35 | 10 of 10 | 10 |
| guard_up 0.5 | 10 of 10 | 10 |
| plain_reader 0.35 | 9 of 10 | 10 |
| plain_reader 0.5 | 10 of 10 | 10 |

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| duel2 vary guard_up 0.5 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.5;react_jitter_s:0.1 | PASS | 154 | 3.7 | 0 | - | 3320c592 |
| duel2 vary guard_up 0.35 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.35;react_jitter_s:0.1 | PASS | 184 | 3.7 | 0 | - | 3320c592 |
| duel2 vary guard_up 0.2 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.2;react_jitter_s:0.1 | PASS | 175 | 3.7 | 0 | - | 3320c592 |
| duel2 vary plain_reader 0.5 | --games=out1n6 --readers=new --vary=1 --style=plain_reader --more=read_tell:0.5;react_jitter_s:0.1 | PASS | 169 | 3.7 | 0 | - | 3320c592 |
| duel2 vary plain_reader 0.35 | --games=out1n6 --readers=new --vary=1 --style=plain_reader --more=read_tell:0.35;react_jitter_s:0.1 | PASS | 172 | 3.7 | 0 | - | 3320c592 |
| duel2 vary dodge 0.5 | --games=out1n6 --readers=new --vary=1 --style=dodge --more=read_tell:0.5;react_jitter_s:0.1 | PASS | 169 | 3.7 | 0 | - | 3320c592 |
| test_db_bosses_unit | - | PASS | 109 | 3.3 | 0 | - | 3320c592 |

duel2 vary guard_up 0.5, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 38 s king 0% hero 74% phase 2 kit 1 king's { "blocked": 10, "dodged": 4, "hit": 1 } hurt by { "king:": 28.0, "king:heavy": 9.8, "barrow_skeleton_1": 26.2, "barrow_skeleton_2": 7.7 } n { "king:": 7, "king:heavy": 4, "barrow_skeleton_1": 4, "barrow_skeleton_2": 1 }
DUEL game out1n6 reader new seed 1: WON 44 s king 0% hero 69% phase 2 kit 1 king's { "blocked": 9, "dodged": 3, "hit": 2, "parried": 1, "guard_break": 1 } hurt by { "king:": 9.9, "king:heavy": 15.1, "barrow_skeleton_1": 23.8, "king:sweep": 22.4, "barrow_skeleton_2": 5.8 } n { "king:": 7, "king:heavy": 3, "barrow_skeleton_1": 3, "king:sweep": 1, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 2: WON 38 s king 0% hero 48% phase 2 kit 2 king's { "blocked": 4, "hit": 5, "dodged": 2, "parried": 1 } hurt by { "king:": 58.9, "king:heavy": 33.7, "king:sweep": 20.5, "barrow_skeleton_1": 25.9, "barrow_skeleton_2": 3.8 } n { "king:": 5, "king:heavy": 3, "king:sweep": 1, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 3: WON 44 s king 0% hero 48% phase 2 kit 1 king's { "blocked": 9, "hit": 2, "dodged": 5 } hurt by { "king:": 13.2, "king:heavy": 9.5, "king:sweep": 20.5, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 39.4 } n { "king:": 6, "king:heavy": 4, "king:sweep": 1, "barrow_skeleton_1": 2, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 4: WON 38 s king 0% hero 49% phase 2 kit 0 king's { "blocked": 10, "dodged": 3, "guard_break": 1 } hurt by { "king:": 11.6, "king:heavy": 4.8, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 19.6 } n { "king:": 8, "king:heavy": 2, "barrow_skeleton_1": 2, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 5: WON 52 s king 0% hero 22% phase 2 kit 5 king's { "blocked": 10, "dodged": 2, "hit": 6, "guard_break": 2 } hurt by { "king:": 11.2, "king:heavy": 64.0, "barrow_skeleton_1": 15.5, "king:sweep": 101.5, "barrow_skeleton_2": 33.9, "barrow_skeleton_3": 2.0 } n { "king:": 8, "king:heavy": 4, "barrow_skeleton_1": 2, "king:sweep": 4, "barrow_skeleton_2": 5, "barrow_skeleton_3": 1 }
DUEL game out1n6 reader new seed 6: WON 38 s king 0% hero 80% phase 2 kit 1 king's { "blocked": 9, "guard_break": 2, "parried": 1, "dodged": 2 } hurt by { "king:": 9.5, "king:heavy": 4.7, "barrow_skeleton_1": 17.9, "barrow_skeleton_2": 33.6 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 8: WON 43 s king 0% hero 58% phase 2 kit 2 king's { "blocked": 9, "dodged": 3, "hit": 3 } hurt by { "king:": 33.2, "king:heavy": 37.3, "barrow_skeleton_1": 24.3, "barrow_skeleton_2": 37.7 } n { "king:": 8, "king:heavy": 4, "barrow_skeleton_1": 3, "barrow_skeleton_2": 7 }
DUEL game out1n6 reader new seed 9: WON 45 s king 0% hero 55% phase 2 kit 0 king's { "blocked": 10, "dodged": 3, "parried": 1, "guard_break": 1 } hurt by { "king:": 8.2, "king:heavy": 9.6, "barrow_skeleton_1": 13.9, "barrow_skeleton_2": 10.3, "barrow_skeleton_3": 3.9 } n { "king:": 6, "king:heavy": 4, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 10: WON 45 s king 0% hero 54% phase 2 kit 0 king's { "blocked": 11, "guard_break": 2, "dodged": 3, "parried": 1 } hurt by { "king:": 11.1, "king:heavy": 7.2, "barrow_skeleton_1": 14.3, "barrow_skeleton_2": 10.3, "barrow_skeleton_3": 3.9 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2, "barrow_skeleton_3": 2 }
TABLE game out1n6 reader new won 10 of 10
```

duel2 vary guard_up 0.35, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 47 s king 0% hero 50% phase 2 kit 1 king's { "blocked": 11, "dodged": 3, "hit": 1, "guard_break": 3 } hurt by { "king:": 8.2, "king:heavy": 12.4, "barrow_skeleton_1": 26.2, "king:sweep": 22.8, "barrow_skeleton_2": 15.8, "barrow_skeleton_3": 10.2 } n { "king:": 6, "king:heavy": 5, "barrow_skeleton_1": 4, "king:sweep": 1, "barrow_skeleton_2": 2, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 1: WON 44 s king 0% hero 69% phase 2 kit 1 king's { "blocked": 9, "dodged": 3, "hit": 2, "parried": 1, "guard_break": 1 } hurt by { "king:": 9.9, "king:heavy": 15.1, "barrow_skeleton_1": 23.8, "king:sweep": 22.4, "barrow_skeleton_2": 5.8 } n { "king:": 7, "king:heavy": 3, "barrow_skeleton_1": 3, "king:sweep": 1, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 2: WON 38 s king 0% hero 48% phase 2 kit 2 king's { "blocked": 4, "hit": 5, "dodged": 2, "parried": 1 } hurt by { "king:": 58.9, "king:heavy": 33.7, "king:sweep": 20.5, "barrow_skeleton_1": 25.9, "barrow_skeleton_2": 3.8 } n { "king:": 5, "king:heavy": 3, "king:sweep": 1, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 3: WON 46 s king 0% hero 75% phase 2 kit 2 king's { "blocked": 9, "hit": 3, "dodged": 4, "guard_break": 1 } hurt by { "king:": 23.6, "king:heavy": 9.7, "king:sweep": 46.6, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 20.0 } n { "king:": 6, "king:heavy": 4, "king:sweep": 2, "barrow_skeleton_1": 2, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 4: WON 38 s king 0% hero 49% phase 2 kit 0 king's { "blocked": 10, "dodged": 3, "guard_break": 1 } hurt by { "king:": 11.6, "king:heavy": 4.8, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 19.6 } n { "king:": 8, "king:heavy": 2, "barrow_skeleton_1": 2, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 5: WON 44 s king 0% hero 58% phase 2 kit 0 king's { "blocked": 11, "dodged": 1, "guard_break": 3, "parried": 1 } hurt by { "king:": 9.5, "king:heavy": 9.6, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 4.0, "barrow_skeleton_3": 4.0 } n { "king:": 7, "king:heavy": 4, "barrow_skeleton_1": 2, "barrow_skeleton_2": 2, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 6: WON 38 s king 0% hero 80% phase 2 kit 1 king's { "blocked": 9, "guard_break": 2, "parried": 1, "dodged": 2 } hurt by { "king:": 9.5, "king:heavy": 4.7, "barrow_skeleton_1": 17.9, "barrow_skeleton_2": 33.6 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 8: WON 52 s king 0% hero 69% phase 2 kit 2 king's { "blocked": 10, "dodged": 3, "guard_break": 3, "hit": 2, "parried": 1 } hurt by { "king:": 25.8, "king:heavy": 39.5, "barrow_skeleton_1": 24.3, "barrow_skeleton_2": 19.7, "barrow_skeleton_3": 11.9 } n { "king:": 7, "king:heavy": 5, "barrow_skeleton_1": 3, "barrow_skeleton_2": 4, "barrow_skeleton_3": 3 }
DUEL game out1n6 reader new seed 9: WON 47 s king 0% hero 65% phase 2 kit 1 king's { "blocked": 12, "dodged": 2, "guard_break": 3, "hit": 1 } hurt by { "king:": 30.1, "king:heavy": 9.8, "barrow_skeleton_1": 21.5, "barrow_skeleton_2": 19.2 } n { "king:": 9, "king:heavy": 4, "barrow_skeleton_1": 5, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 10: WON 45 s king 0% hero 54% phase 2 kit 0 king's { "blocked": 11, "guard_break": 2, "dodged": 3, "parried": 1 } hurt by { "king:": 11.1, "king:heavy": 7.2, "barrow_skeleton_1": 14.3, "barrow_skeleton_2": 10.3, "barrow_skeleton_3": 3.9 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2, "barrow_skeleton_3": 2 }
TABLE game out1n6 reader new won 10 of 10
```

duel2 vary guard_up 0.2, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 54 s king 0% hero 69% phase 2 kit 1 king's { "blocked": 15, "guard_break": 7 } hurt by { "king:": 14.0, "king:heavy": 11.9, "barrow_skeleton_1": 23.3, "barrow_skeleton_2": 17.1, "barrow_skeleton_3": 10.1 } n { "king:": 10, "king:heavy": 5, "barrow_skeleton_1": 3, "barrow_skeleton_2": 3, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 1: WON 40 s king 0% hero 52% phase 2 kit 0 king's { "blocked": 11, "guard_break": 1, "dodged": 3 } hurt by { "king:": 9.7, "king:heavy": 9.3, "barrow_skeleton_1": 19.5, "barrow_skeleton_2": 10.2 } n { "king:": 7, "king:heavy": 4, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 2: WON 44 s king 0% hero 57% phase 2 kit 1 king's { "blocked": 9, "hit": 2, "guard_break": 4, "dodged": 2 } hurt by { "king:": 27.2, "king:heavy": 6.8, "king:sweep": 20.5, "barrow_skeleton_1": 26.1, "barrow_skeleton_2": 7.8 } n { "king:": 7, "king:heavy": 3, "king:sweep": 1, "barrow_skeleton_1": 4, "barrow_skeleton_2": 1 }
DUEL game out1n6 reader new seed 3: WON 49 s king 0% hero 69% phase 2 kit 2 king's { "blocked": 10, "hit": 3, "dodged": 3, "guard_break": 2 } hurt by { "king:": 43.7, "king:heavy": 12.2, "king:sweep": 20.5, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 20.0, "barrow_skeleton_3": 10.1 } n { "king:": 7, "king:heavy": 5, "king:sweep": 1, "barrow_skeleton_1": 2, "barrow_skeleton_2": 4, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 4: WON 53 s king 0% hero 52% phase 2 kit 1 king's { "blocked": 13, "guard_break": 5, "hit": 2, "dodged": 1 } hurt by { "king:": 44.9, "king:heavy": 11.8, "barrow_skeleton_1": 17.5, "barrow_skeleton_2": 7.7, "barrow_skeleton_3": 12.1 } n { "king:": 10, "king:heavy": 5, "barrow_skeleton_1": 3, "barrow_skeleton_2": 1, "barrow_skeleton_3": 3 }
DUEL game out1n6 reader new seed 5: WON 44 s king 0% hero 58% phase 2 kit 0 king's { "blocked": 11, "dodged": 1, "guard_break": 3, "parried": 1 } hurt by { "king:": 9.5, "king:heavy": 9.6, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 4.0, "barrow_skeleton_3": 4.0 } n { "king:": 7, "king:heavy": 4, "barrow_skeleton_1": 2, "barrow_skeleton_2": 2, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 6: WON 48 s king 0% hero 67% phase 2 kit 1 king's { "blocked": 11, "guard_break": 5, "parried": 1, "dodged": 1 } hurt by { "king:": 9.5, "king:heavy": 9.7, "barrow_skeleton_1": 17.9, "barrow_skeleton_2": 41.3 } n { "king:": 7, "king:heavy": 4, "barrow_skeleton_1": 3, "barrow_skeleton_2": 6 }
DUEL game out1n6 reader new seed 8: WON 52 s king 0% hero 69% phase 2 kit 2 king's { "blocked": 10, "dodged": 3, "guard_break": 3, "hit": 2, "parried": 1 } hurt by { "king:": 25.8, "king:heavy": 39.5, "barrow_skeleton_1": 24.3, "barrow_skeleton_2": 19.7, "barrow_skeleton_3": 11.9 } n { "king:": 7, "king:heavy": 5, "barrow_skeleton_1": 3, "barrow_skeleton_2": 4, "barrow_skeleton_3": 3 }
DUEL game out1n6 reader new seed 9: WON 47 s king 0% hero 65% phase 2 kit 1 king's { "blocked": 12, "dodged": 2, "guard_break": 3, "hit": 1 } hurt by { "king:": 30.1, "king:heavy": 9.8, "barrow_skeleton_1": 21.5, "barrow_skeleton_2": 19.2 } n { "king:": 9, "king:heavy": 4, "barrow_skeleton_1": 5, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 10: WON 56 s king 0% hero 65% phase 2 kit 1 king's { "blocked": 14, "guard_break": 7, "dodged": 1 } hurt by { "king:": 13.9, "king:heavy": 9.8, "barrow_skeleton_1": 14.3, "barrow_skeleton_2": 9.8, "barrow_skeleton_3": 33.3 } n { "king:": 10, "king:heavy": 4, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2, "barrow_skeleton_3": 5 }
TABLE game out1n6 reader new won 10 of 10
```

duel2 vary plain_reader 0.5, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 38 s king 0% hero 67% phase 2 kit 2 king's { "hit": 3, "dodged": 5, "blocked": 4, "parried": 1 } hurt by { "king:": 31.6, "king:heavy": 7.4, "barrow_skeleton_1": 61.2, "king:sweep": 22.9 } n { "king:": 3, "king:heavy": 3, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n6 reader new seed 1: WON 38 s king 0% hero 54% phase 2 kit 2 king's { "hit": 4, "blocked": 2, "dodged": 3, "parried": 1 } hurt by { "king:": 48.5, "king:heavy": 32.3, "barrow_skeleton_1": 55.6 } n { "king:": 4, "king:heavy": 2, "barrow_skeleton_1": 7 }
DUEL game out1n6 reader new seed 2: WON 42 s king 0% hero 43% phase 2 kit 3 king's { "hit": 6, "parried": 2, "blocked": 2, "dodged": 2 } hurt by { "king:": 103.6, "king:heavy": 4.8, "barrow_skeleton_1": 59.1 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 8 }
DUEL game out1n6 reader new seed 3: WON 33 s king 0% hero 75% phase 2 kit 2 king's { "parried": 4, "hit": 4, "blocked": 2 } hurt by { "king:": 49.3, "king:heavy": 34.6, "barrow_skeleton_1": 31.7 } n { "king:": 3, "king:heavy": 3, "barrow_skeleton_1": 4 }
DUEL game out1n6 reader new seed 4: WON 37 s king 0% hero 51% phase 2 kit 2 king's { "parried": 2, "hit": 6, "blocked": 1, "dodged": 3 } hurt by { "king:": 103.4, "king:heavy": 2.2, "barrow_skeleton_1": 33.9 } n { "king:": 6, "king:heavy": 1, "barrow_skeleton_1": 5 }
DUEL game out1n6 reader new seed 5: WON 32 s king 0% hero 74% phase 2 kit 2 king's { "parried": 2, "hit": 4, "blocked": 3, "dodged": 2 } hurt by { "king:": 71.1, "king:heavy": 7.1, "barrow_skeleton_1": 37.9 } n { "king:": 4, "king:heavy": 3, "barrow_skeleton_1": 7 }
DUEL game out1n6 reader new seed 6: WON 41 s king 0% hero 46% phase 2 kit 5 king's { "hit": 7, "blocked": 4, "dodged": 1, "parried": 1 } hurt by { "king:": 99.0, "king:heavy": 7.0, "barrow_skeleton_1": 74.6, "king:sweep": 23.3 } n { "king:": 7, "king:heavy": 3, "barrow_skeleton_1": 10, "king:sweep": 1 }
DUEL game out1n6 reader new seed 8: WON 51 s king 0% hero 19% phase 2 kit 5 king's { "parried": 3, "hit": 6, "blocked": 2, "dodged": 1 } hurt by { "king:": 68.1, "king:heavy": 64.5, "barrow_skeleton_1": 98.9 } n { "king:": 4, "king:heavy": 4, "barrow_skeleton_1": 13 }
DUEL game out1n6 reader new seed 9: WON 52 s king 0% hero 60% phase 2 kit 4 king's { "hit": 4, "blocked": 5, "dodged": 3, "parried": 3 } hurt by { "king:": 67.5, "king:heavy": 9.8, "barrow_skeleton_1": 93.5 } n { "king:": 5, "king:heavy": 4, "barrow_skeleton_1": 14 }
DUEL game out1n6 reader new seed 10: WON 46 s king 0% hero 42% phase 2 kit 4 king's { "hit": 5, "blocked": 4, "dodged": 2, "parried": 1 } hurt by { "king:": 85.7, "king:heavy": 7.1, "barrow_skeleton_1": 95.5 } n { "king:": 6, "king:heavy": 3, "barrow_skeleton_1": 12 }
TABLE game out1n6 reader new won 10 of 10
```

duel2 vary plain_reader 0.35, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 45 s king 0% hero 31% phase 2 kit 5 king's { "hit": 7, "dodged": 3, "blocked": 5, "parried": 1 } hurt by { "king:": 104.7, "king:heavy": 9.9, "barrow_skeleton_1": 81.6, "king:sweep": 22.9 } n { "king:": 7, "king:heavy": 4, "barrow_skeleton_1": 10, "king:sweep": 1 }
DUEL game out1n6 reader new seed 1: dead 40 s king 19% hero 0% phase 2 kit 5 king's { "hit": 10, "blocked": 1, "dodged": 3, "downed": 1 } hurt by { "king:": 131.2, "king:heavy": 46.4, "barrow_skeleton_1": 15.7, "king:sweep": 22.5, "barrow_skeleton_2": 34.1 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 2, "king:sweep": 1, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 2: WON 47 s king 0% hero 6% phase 2 kit 5 king's { "hit": 8, "parried": 2, "blocked": 2, "dodged": 1 } hurt by { "king:": 120.6, "king:heavy": 34.8, "barrow_skeleton_1": 88.7 } n { "king:": 7, "king:heavy": 3, "barrow_skeleton_1": 11 }
DUEL game out1n6 reader new seed 3: WON 34 s king 0% hero 48% phase 2 kit 4 king's { "parried": 3, "hit": 6, "blocked": 1 } hurt by { "king:": 69.5, "king:heavy": 62.1, "barrow_skeleton_1": 50.6 } n { "king:": 4, "king:heavy": 3, "barrow_skeleton_1": 7 }
DUEL game out1n6 reader new seed 4: WON 43 s king 0% hero 45% phase 2 kit 2 king's { "parried": 4, "hit": 4, "blocked": 1, "dodged": 2 } hurt by { "king:": 67.1, "king:heavy": 2.2, "barrow_skeleton_1": 76.3 } n { "king:": 4, "king:heavy": 1, "barrow_skeleton_1": 11 }
DUEL game out1n6 reader new seed 5: WON 34 s king 0% hero 58% phase 2 kit 2 king's { "parried": 4, "hit": 4, "blocked": 2 } hurt by { "king:": 50.5, "king:heavy": 34.8, "barrow_skeleton_1": 23.3, "barrow_skeleton_2": 24.3 } n { "king:": 3, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 6: WON 53 s king 0% hero 22% phase 2 kit 5 king's { "hit": 6, "dodged": 3, "parried": 1, "blocked": 1 } hurt by { "king:": 77.4, "king:heavy": 29.7, "barrow_skeleton_1": 121.7 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 16 }
DUEL game out1n6 reader new seed 8: WON 50 s king 0% hero 20% phase 2 kit 5 king's { "hit": 6, "parried": 2, "blocked": 5, "dodged": 1 } hurt by { "king:": 52.8, "king:heavy": 7.1, "king:sweep": 70.1, "barrow_skeleton_1": 100.5 } n { "king:": 5, "king:heavy": 3, "king:sweep": 3, "barrow_skeleton_1": 14 }
DUEL game out1n6 reader new seed 9: WON 49 s king 0% hero 3% phase 2 kit 5 king's { "hit": 7, "blocked": 4, "dodged": 1, "parried": 2 } hurt by { "king:": 102.7, "king:heavy": 7.3, "barrow_skeleton_1": 113.9, "king:sweep": 23.3 } n { "king:": 7, "king:heavy": 3, "barrow_skeleton_1": 15, "king:sweep": 1 }
DUEL game out1n6 reader new seed 10: WON 48 s king 0% hero 34% phase 2 kit 5 king's { "hit": 7, "parried": 2, "missed": 1, "dodged": 2, "blocked": 2 } hurt by { "king:": 84.0, "king:heavy": 61.8, "barrow_skeleton_1": 8.2, "barrow_skeleton_2": 62.8 } n { "king:": 5, "king:heavy": 4, "barrow_skeleton_1": 1, "barrow_skeleton_2": 8 }
TABLE game out1n6 reader new won 9 of 10
```

duel2 vary dodge 0.5, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 45 s king 0% hero 47% phase 2 kit 4 king's { "hit": 6, "dodged": 9 } hurt by { "king:": 81.4, "barrow_skeleton_1": 72.4, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 9, "king:heavy": 1 }
DUEL game out1n6 reader new seed 1: WON 37 s king 0% hero 82% phase 2 kit 2 king's { "hit": 4, "dodged": 6, "blocked": 1 } hurt by { "king:": 44.9, "king:heavy": 31.2, "barrow_skeleton_1": 8.0, "barrow_skeleton_2": 24.2 } n { "king:": 3, "king:heavy": 2, "barrow_skeleton_1": 1, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 2: WON 35 s king 0% hero 48% phase 2 kit 1 king's { "hit": 4, "dodged": 8 } hurt by { "king:": 69.7, "barrow_skeleton_1": 27.4 } n { "king:": 4, "barrow_skeleton_1": 5 }
DUEL game out1n6 reader new seed 3: WON 42 s king 0% hero 48% phase 2 kit 2 king's { "dodged": 8, "hit": 6, "guard_break": 1 } hurt by { "king:": 81.4, "king:heavy": 27.3, "barrow_skeleton_1": 34.0 } n { "king:": 5, "king:heavy": 1, "barrow_skeleton_1": 5 }
DUEL game out1n6 reader new seed 4: WON 37 s king 0% hero 63% phase 2 kit 2 king's { "dodged": 7, "hit": 5 } hurt by { "king:": 86.4, "barrow_skeleton_1": 41.4 } n { "king:": 5, "barrow_skeleton_1": 6 }
DUEL game out1n6 reader new seed 5: WON 44 s king 0% hero 62% phase 2 kit 1 king's { "dodged": 9, "hit": 2, "parried": 1 } hurt by { "king:": 32.9, "barrow_skeleton_1": 50.4 } n { "king:": 2, "barrow_skeleton_1": 7 }
DUEL game out1n6 reader new seed 6: WON 45 s king 0% hero 55% phase 2 kit 3 king's { "hit": 4, "dodged": 9 } hurt by { "king:": 47.8, "king:heavy": 27.3, "barrow_skeleton_1": 80.8 } n { "king:": 3, "king:heavy": 1, "barrow_skeleton_1": 11 }
DUEL game out1n6 reader new seed 8: WON 54 s king 0% hero 21% phase 2 kit 5 king's { "dodged": 9, "hit": 6 } hurt by { "barrow_skeleton_1": 96.7, "king:": 73.2, "king:heavy": 60.0 } n { "barrow_skeleton_1": 12, "king:": 4, "king:heavy": 2 }
DUEL game out1n6 reader new seed 9: WON 41 s king 0% hero 71% phase 2 kit 1 king's { "hit": 2, "dodged": 12 } hurt by { "king:": 35.0, "barrow_skeleton_1": 39.7 } n { "king:": 2, "barrow_skeleton_1": 5 }
DUEL game out1n6 reader new seed 10: WON 43 s king 0% hero 57% phase 2 kit 4 king's { "hit": 5, "dodged": 8 } hurt by { "king:": 65.2, "barrow_skeleton_1": 23.4, "barrow_skeleton_2": 55.8, "king:heavy": 29.7 } n { "king:": 4, "barrow_skeleton_1": 3, "barrow_skeleton_2": 7, "king:heavy": 1 }
TABLE game out1n6 reader new won 10 of 10
```
