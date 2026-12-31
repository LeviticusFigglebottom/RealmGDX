# Result 1231_191907_dungeons-t24-p4_gt4 (part, 19:33 UTC, 6 to come)
- branch: claude/prod-dungeons-trial24-p4; run on 3320c592; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

taken by GT4: the measurement (six duel2 runs), test_db_barrow_king and test_db_bosses_unit.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| duel2 vary guard_up 0.5 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.5;react_jitter_s:0.1 | PASS | 154 | 3.7 | 0 | - | 3320c592 |
| duel2 vary guard_up 0.35 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.35;react_jitter_s:0.1 | PASS | 184 | 3.7 | 0 | - | 3320c592 |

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

To come: test_db_bosses_unit, test_db_barrow_king, duel2 vary guard_up 0.2, duel2 vary plain_reader 0.5, duel2 vary plain_reader 0.35, duel2 vary dodge 0.5
