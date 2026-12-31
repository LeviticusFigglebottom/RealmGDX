# Result 1231_181324_dungeons-king3-p4_gt4 (part, 18:21 UTC, 6 to come)
- branch: claude/prod-dungeons-trial9-p4; run on a5b071bf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| duel2 a dodge | --readers=new --games=out1n6,out1n3,out1n1 --style=dodge --more=draughts:2 | PASS | 224 | 3.7 | 0 | - | a5b071bf |
| duel2 b guard | --readers=new --games=out1n6,out1n3,out1n1 --style=guard --more=draughts:2 | PASS | 183 | 3.7 | 0 | - | a5b071bf |

duel2 a dodge, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 65 s king 0% hero 74% phase 2 kit 1 king's { "dodged": 16, "blocked": 2, "guard_break": 1, "hit": 2 } hurt by { "king:": 36.0, "barrow_skeleton_1": 32.0, "king:heavy": 2.4 } n { "king:": 3, "barrow_skeleton_1": 7, "king:heavy": 1 }
DUEL game out1n6 reader new seed 1: WON 52 s king 0% hero 56% phase 2 kit 0 king's { "dodged": 15, "blocked": 2, "hit": 1 } hurt by { "king:": 21.3, "barrow_skeleton_1": 19.6, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 4, "king:heavy": 1 }
DUEL game out1n6 reader new seed 2: WON 51 s king 0% hero 59% phase 2 kit 0 king's { "dodged": 13, "hit": 1, "blocked": 2, "guard_break": 1 } hurt by { "king:": 16.1, "barrow_skeleton_1": 21.9, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 3: WON 61 s king 0% hero 75% phase 2 kit 0 king's { "dodged": 18, "blocked": 2, "hit": 1, "guard_break": 1 } hurt by { "king:": 18.5, "barrow_skeleton_1": 3.8, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 4: WON 53 s king 0% hero 68% phase 2 kit 1 king's { "dodged": 13, "blocked": 2, "guard_break": 1, "hit": 2 } hurt by { "king:": 46.3, "barrow_skeleton_1": 28.2, "king:heavy": 2.4 } n { "king:": 3, "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 5: WON 54 s king 0% hero 69% phase 2 kit 2 king's { "dodged": 11, "blocked": 2, "guard_break": 1, "hit": 3 } hurt by { "king:": 65.4, "barrow_skeleton_1": 52.3, "king:heavy": 2.4 } n { "king:": 4, "barrow_skeleton_1": 8, "king:heavy": 1 }
DUEL game out1n6 reader new seed 6: WON 52 s king 0% hero 58% phase 2 kit 1 king's { "dodged": 12, "blocked": 2, "guard_break": 1, "hit": 3 } hurt by { "king:": 35.9, "barrow_skeleton_1": 17.8, "king:heavy": 32.4 } n { "king:": 3, "barrow_skeleton_1": 3, "king:heavy": 2 }
DUEL game out1n6 reader new seed 8: WON 63 s king 0% hero 48% phase 2 kit 0 king's { "dodged": 17, "blocked": 2, "guard_break": 1, "hit": 1 } hurt by { "king:": 18.8, "barrow_skeleton_1": 30.2, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 6, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: WON 46 s king 0% hero 68% phase 2 kit 0 king's { "dodged": 12, "blocked": 2, "guard_break": 1 } hurt by { "king:": 1.4, "barrow_skeleton_1": 27.6, "king:heavy": 2.4 } n { "king:": 1, "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 10: WON 52 s king 0% hero 60% phase 2 kit 1 king's { "dodged": 13, "blocked": 1, "guard_break": 1, "hit": 3 } hurt by { "king:": 55.9, "barrow_skeleton_1": 28.1 } n { "king:": 4, "barrow_skeleton_1": 5 }
TABLE game out1n6 reader new won 10 of 10
DUEL game out1n3 reader new seed 7: WON 65 s king 0% hero 74% phase 2 kit 1 king's { "dodged": 16, "blocked": 2, "guard_break": 1, "hit": 2 } hurt by { "king:": 36.0, "barrow_skeleton_1": 32.0, "king:heavy": 2.4 } n { "king:": 3, "barrow_skeleton_1": 7, "king:heavy": 1 }
DUEL game out1n3 reader new seed 1: WON 52 s king 0% hero 56% phase 2 kit 0 king's { "dodged": 15, "blocked": 2, "hit": 1 } hurt by { "king:": 21.3, "barrow_skeleton_1": 19.6, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 4, "king:heavy": 1 }
DUEL game out1n3 reader new seed 2: WON 51 s king 0% hero 59% phase 2 kit 0 king's { "dodged": 13, "hit": 1, "blocked": 2, "guard_break": 1 } hurt by { "king:": 16.1, "barrow_skeleton_1": 21.9, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n3 reader new seed 3: WON 61 s king 0% hero 75% phase 2 kit 0 king's { "dodged": 18, "blocked": 2, "hit": 1, "guard_break": 1 } hurt by { "king:": 18.5, "barrow_skeleton_1": 3.8, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 2, "king:heavy": 1 }
DUEL game out1n3 reader new seed 4: WON 53 s king 0% hero 68% phase 2 kit 1 king's { "dodged": 13, "blocked": 2, "guard_break": 1, "hit": 2 } hurt by { "king:": 46.3, "barrow_skeleton_1": 28.2, "king:heavy": 2.4 } n { "king:": 3, "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n3 reader new seed 5: WON 54 s king 0% hero 69% phase 2 kit 2 king's { "dodged": 11, "blocked": 2, "guard_break": 1, "hit": 3 } hurt by { "king:": 65.4, "barrow_skeleton_1": 52.3, "king:heavy": 2.4 } n { "king:": 4, "barrow_skeleton_1": 8, "king:heavy": 1 }
DUEL game out1n3 reader new seed 6: WON 52 s king 0% hero 58% phase 2 kit 1 king's { "dodged": 12, "blocked": 2, "guard_break": 1, "hit": 3 } hurt by { "king:": 35.9, "barrow_skeleton_1": 17.8, "king:heavy": 32.4 } n { "king:": 3, "barrow_skeleton_1": 3, "king:heavy": 2 }
DUEL game out1n3 reader new seed 8: WON 63 s king 0% hero 48% phase 2 kit 0 king's { "dodged": 17, "blocked": 2, "guard_break": 1, "hit": 1 } hurt by { "king:": 18.8, "barrow_skeleton_1": 30.2, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 6, "king:heavy": 1 }
DUEL game out1n3 reader new seed 9: WON 46 s king 0% hero 68% phase 2 kit 0 king's { "dodged": 12, "blocked": 2, "guard_break": 1 } hurt by { "king:": 1.4, "barrow_skeleton_1": 27.6, "king:heavy": 2.4 } n { "king:": 1, "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n3 reader new seed 10: WON 52 s king 0% hero 60% phase 2 kit 1 king's { "dodged": 13, "blocked": 1, "guard_break": 1, "hit": 3 } hurt by { "king:": 55.9, "barrow_skeleton_1": 28.1 } n { "king:": 4, "barrow_skeleton_1": 5 }
TABLE game out1n3 reader new won 10 of 10
DUEL game out1n1 reader new seed 7: WON 65 s king 0% hero 74% phase 2 kit 1 king's { "dodged": 16, "blocked": 2, "guard_break": 1, "hit": 2 } hurt by { "king:": 36.0, "barrow_skeleton_1": 32.0, "king:heavy": 2.4 } n { "king:": 3, "barrow_skeleton_1": 7, "king:heavy": 1 }
DUEL game out1n1 reader new seed 1: WON 52 s king 0% hero 56% phase 2 kit 0 king's { "dodged": 15, "blocked": 2, "hit": 1 } hurt by { "king:": 21.3, "barrow_skeleton_1": 19.6, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 4, "king:heavy": 1 }
DUEL game out1n1 reader new seed 2: WON 51 s king 0% hero 59% phase 2 kit 0 king's { "dodged": 13, "hit": 1, "blocked": 2, "guard_break": 1 } hurt by { "king:": 16.1, "barrow_skeleton_1": 21.9, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n1 reader new seed 3: WON 61 s king 0% hero 75% phase 2 kit 0 king's { "dodged": 18, "blocked": 2, "hit": 1, "guard_break": 1 } hurt by { "king:": 18.5, "barrow_skeleton_1": 3.8, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 2, "king:heavy": 1 }
DUEL game out1n1 reader new seed 4: WON 53 s king 0% hero 68% phase 2 kit 1 king's { "dodged": 13, "blocked": 2, "guard_break": 1, "hit": 2 } hurt by { "king:": 46.3, "barrow_skeleton_1": 28.2, "king:heavy": 2.4 } n { "king:": 3, "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n1 reader new seed 5: WON 54 s king 0% hero 69% phase 2 kit 2 king's { "dodged": 11, "blocked": 2, "guard_break": 1, "hit": 3 } hurt by { "king:": 65.4, "barrow_skeleton_1": 52.3, "king:heavy": 2.4 } n { "king:": 4, "barrow_skeleton_1": 8, "king:heavy": 1 }
DUEL game out1n1 reader new seed 6: WON 52 s king 0% hero 58% phase 2 kit 1 king's { "dodged": 12, "blocked": 2, "guard_break": 1, "hit": 3 } hurt by { "king:": 35.9, "barrow_skeleton_1": 17.8, "king:heavy": 32.4 } n { "king:": 3, "barrow_skeleton_1": 3, "king:heavy": 2 }
DUEL game out1n1 reader new seed 8: WON 63 s king 0% hero 48% phase 2 kit 0 king's { "dodged": 17, "blocked": 2, "guard_break": 1, "hit": 1 } hurt by { "king:": 18.8, "barrow_skeleton_1": 30.2, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 6, "king:heavy": 1 }
DUEL game out1n1 reader new seed 9: WON 46 s king 0% hero 68% phase 2 kit 0 king's { "dodged": 12, "blocked": 2, "guard_break": 1 } hurt by { "king:": 1.4, "barrow_skeleton_1": 27.6, "king:heavy": 2.4 } n { "king:": 1, "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n1 reader new seed 10: WON 52 s king 0% hero 60% phase 2 kit 1 king's { "dodged": 13, "blocked": 1, "guard_break": 1, "hit": 3 } hurt by { "king:": 55.9, "barrow_skeleton_1": 28.1 } n { "king:": 4, "barrow_skeleton_1": 5 }
TABLE game out1n1 reader new won 10 of 10
```

duel2 b guard, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 1: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 2: WON 22 s king 0% hero 84% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "barrow_skeleton_1": 10.0, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 3: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 4: WON 25 s king 0% hero 68% phase 2 kit 0 king's { "parried": 4, "blocked": 3, "hit": 1 } hurt by { "king:": 18.9, "king:heavy": 5.0, "barrow_skeleton_1": 8.0 } n { "king:": 2, "king:heavy": 2, "barrow_skeleton_1": 1 }
DUEL game out1n6 reader new seed 5: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 6: WON 22 s king 0% hero 64% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "hit": 1 } hurt by { "king:": 22.8, "barrow_skeleton_1": 10.0, "king:heavy": 2.4 } n { "king:": 3, "barrow_skeleton_1": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 8: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 10: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
TABLE game out1n6 reader new won 10 of 10
DUEL game out1n3 reader new seed 7: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n3 reader new seed 1: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n3 reader new seed 2: WON 22 s king 0% hero 84% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "barrow_skeleton_1": 10.0, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 2, "king:heavy": 1 }
DUEL game out1n3 reader new seed 3: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n3 reader new seed 4: WON 25 s king 0% hero 68% phase 2 kit 0 king's { "parried": 4, "blocked": 3, "hit": 1 } hurt by { "king:": 18.9, "king:heavy": 5.0, "barrow_skeleton_1": 8.0 } n { "king:": 2, "king:heavy": 2, "barrow_skeleton_1": 1 }
DUEL game out1n3 reader new seed 5: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n3 reader new seed 6: WON 22 s king 0% hero 64% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "hit": 1 } hurt by { "king:": 22.8, "barrow_skeleton_1": 10.0, "king:heavy": 2.4 } n { "king:": 3, "barrow_skeleton_1": 2, "king:heavy": 1 }
DUEL game out1n3 reader new seed 8: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n3 reader new seed 9: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n3 reader new seed 10: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
TABLE game out1n3 reader new won 10 of 10
DUEL game out1n1 reader new seed 7: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n1 reader new seed 1: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n1 reader new seed 2: WON 22 s king 0% hero 84% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "barrow_skeleton_1": 10.0, "king:heavy": 2.4 } n { "king:": 2, "barrow_skeleton_1": 2, "king:heavy": 1 }
DUEL game out1n1 reader new seed 3: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n1 reader new seed 4: WON 25 s king 0% hero 68% phase 2 kit 0 king's { "parried": 4, "blocked": 3, "hit": 1 } hurt by { "king:": 18.9, "king:heavy": 5.0, "barrow_skeleton_1": 8.0 } n { "king:": 2, "king:heavy": 2, "barrow_skeleton_1": 1 }
DUEL game out1n1 reader new seed 5: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n1 reader new seed 6: WON 22 s king 0% hero 64% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "hit": 1 } hurt by { "king:": 22.8, "barrow_skeleton_1": 10.0, "king:heavy": 2.4 } n { "king:": 3, "barrow_skeleton_1": 2, "king:heavy": 1 }
DUEL game out1n1 reader new seed 8: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n1 reader new seed 9: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
DUEL game out1n1 reader new seed 10: WON 21 s king 0% hero 94% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "guard_break": 1 } hurt by { "king:": 3.0, "king:heavy": 2.4 } n { "king:": 2, "king:heavy": 1 }
TABLE game out1n1 reader new won 10 of 10
```

To come: test_site_made, test_db_bosses_unit, test_db_lord_ship, duel2 c plain_reader read_tell 0.5, duel2 d plain_reader read_tell 0.35, duel2 e steps_out
