# Result 1231_201527_dungeons-t33-p4_gt4 (part, 20:19 UTC, 7 to come)
- branch: claude/prod-dungeons-trial33-p4; run on 413ccf41; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

taken by GT4: all of it, the seven duel2 runs and test_db_barrow_king. The table comes when they have ended.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| duel2 1 guard_up 0.2 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.2;react_jitter_s:0.1 | PASS | 153 | 3.8 | 0 | - | 413ccf41 |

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

To come: test_db_barrow_king, duel2 2 guard_up 0.35, duel2 3 guard_up 0.5, duel2 4 guard_up 0.2 press 0.6, duel2 5 guard_up 0.2 press 0.2, duel2 6 dodge 0.35 one press, duel2 7 plain_reader 0.35
