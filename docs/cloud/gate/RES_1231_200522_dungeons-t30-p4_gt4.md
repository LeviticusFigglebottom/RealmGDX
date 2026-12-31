# Result 1231_200522_dungeons-t30-p4_gt4 (FINAL)
- branch: claude/prod-dungeons-trial30-p4; run on b3b8bbb0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 4 pass, 1 not green; SCRIPT ERROR 0

taken by GT4: the four duel2 runs a to d, and test_db_barrow_king. test_db_barrow_refuge and test_db_barrow_e2e are free.

| run | won | different fights of 10 | seconds, mean | hero left, mean | hurt by (health lost, all ten) |
|---|---|---|---|---|---|
| a guard_up 0.2 | 10 of 10 | 10 | 44 | 64% | king: 598, barrow_skeleton_2 232, barrow_skeleton_1 219, king:heavy 128, king:sweep 73, barrow_skeleton_3 8 |
| b guard_up 0.35 | 10 of 10 | 10 | 43 | 61% | king: 584, barrow_skeleton_2 200, barrow_skeleton_1 187, king:heavy 168, king:sweep 47, barrow_skeleton_3 34 |
| c guard_up 0.5 | 10 of 10 | 10 | 39 | 62% | king: 405, barrow_skeleton_1 211, barrow_skeleton_2 161, king:heavy 121, king:sweep 24 |
| d guard_up 0.2 held 3 | 10 of 10 | 10 | 42 | 63% | king: 585, barrow_skeleton_1 199, barrow_skeleton_2 196, king:sweep 94, king:heavy 88, barrow_skeleton_3 24 |

Run (a), the BLOW lines of its first two fights, each closed by its DUEL line:
```
BLOW 3.95 blocked  shown 0.75 lost 1, hero state 4 breath 94 reel 0.90 recover, step 1.73
BLOW 5.65 blocked  shown 0.75 lost 1, hero state 4 breath 94 reel 0.90 recover, step 1.49
BLOW 8.05 guard_break sweep shown 1.43 lost 0, hero state 8 breath 75 reel 0.10 recover, step 1.49
BLOW 8.90 hit  shown 0.70 lost 15, hero state 7 breath 83 reel 0.90 recover, step 1.49
BLOW 10.55 blocked  shown 0.75 lost 1, hero state 4 breath 92 reel 0.90 recover, step 1.49
BLOW 13.10 blocked heavy shown 1.57 lost 2, hero state 4 breath 89 reel 0.90 recover, step 1.49
BLOW 17.55 guard_break sweep shown 1.34 lost 0, hero state 8 breath 72 reel 0.10 recover, step 1.49
BLOW 18.40 hit  shown 0.70 lost 17, hero state 7 breath 81 reel 0.90 recover, step 1.49
BLOW 22.55 guard_break sweep shown 1.34 lost 0, hero state 8 breath 71 reel 0.10 recover, step 1.96
BLOW 24.80 blocked  shown 0.70 lost 1, hero state 4 breath 80 reel 0.90 recover, step 1.98
BLOW 27.90 guard_break  shown 0.70 lost 0, hero state 8 breath 58 reel 0.10 recover, step 1.92
BLOW 28.70 hit  shown 0.70 lost 17, hero state 7 breath 66 reel 0.90 recover, step 1.57
BLOW 30.30 blocked  shown 0.70 lost 1, hero state 4 breath 72 reel 0.90 recover, step 1.49
BLOW 31.90 blocked  shown 0.70 lost 1, hero state 4 breath 76 reel 0.90 recover, step 1.49
BLOW 38.25 dodged sweep shown 1.30 lost 0, hero state 5 breath 82 reel 0.90 recover, step 2.00
BLOW 39.90 blocked  shown 0.70 lost 2, hero state 4 breath 82 reel 0.90 recover, step 1.49
BLOW 41.50 blocked  shown 0.70 lost 2, hero state 4 breath 85 reel 0.90 recover, step 1.49
BLOW 43.60 hit sweep shown 1.16 lost 26, hero state 7 breath 82 reel 0.90 recover, step 1.49
BLOW 45.20 blocked  shown 0.70 lost 2, hero state 4 breath 80 reel 0.90 recover, step 1.49
DUEL game out1n6 reader new seed 7: WON 44 s king 0% hero 48% phase 2 kit 2 king's { "blocked": 10, "guard_break": 4, "hit": 4, "dodged": 1 } hurt by { "king:": 61.4, "king:heavy": 2.3, "barrow_skeleton_1": 28.3, "barrow_skeleton_2": 24.6, "king:sweep": 26.4 } n { "king:": 12, "king:heavy": 1, "barrow_skeleton_1": 5, "barrow_skeleton_2": 3, "king:sweep": 1 }
BLOW 4.05 blocked  shown 0.75 lost 1, hero state 4 breath 94 reel 0.90 recover, step 1.65
BLOW 5.75 blocked  shown 0.75 lost 1, hero state 4 breath 94 reel 0.90 recover, step 1.49
BLOW 8.15 guard_break sweep shown 1.43 lost 0, hero state 8 breath 75 reel 0.10 recover, step 1.49
BLOW 9.00 hit  shown 0.70 lost 15, hero state 7 breath 84 reel 0.90 recover, step 1.49
BLOW 10.65 blocked  shown 0.75 lost 1, hero state 4 breath 92 reel 0.90 recover, step 1.49
BLOW 13.20 blocked heavy shown 1.57 lost 2, hero state 4 breath 90 reel 0.90 recover, step 1.49
BLOW 17.55 dodged sweep shown 1.34 lost 0, hero state 5 breath 82 reel 0.90 recover, step 1.49
BLOW 21.10 hit  shown 0.70 lost 18, hero state 7 breath 89 reel 0.90 recover, step 2.00
BLOW 25.05 dodged sweep shown 1.34 lost 0, hero state 5 breath 82 reel 0.90 recover, step 1.80
BLOW 26.70 blocked  shown 0.70 lost 1, hero state 4 breath 84 reel 0.90 recover, step 1.49
BLOW 28.30 blocked  shown 0.70 lost 1, hero state 4 breath 88 reel 0.90 recover, step 1.49
BLOW 30.55 dodged sweep shown 1.34 lost 0, hero state 5 breath 82 reel 0.90 recover, step 1.49
BLOW 36.20 blocked  shown 0.70 lost 2, hero state 4 breath 88 reel 0.90 recover, step 2.00
BLOW 37.80 blocked  shown 0.70 lost 2, hero state 4 breath 87 reel 0.90 recover, step 1.49
BLOW 41.40 dodged sweep shown 1.16 lost 0, hero state 5 breath 82 reel 0.90 recover, step 1.97
DUEL game out1n6 reader new seed 1: WON 40 s king 0% hero 64% phase 2 kit 1 king's { "blocked": 8, "guard_break": 1, "hit": 2, "dodged": 4 } hurt by { "king:": 42.5, "king:heavy": 2.1, "barrow_skeleton_1": 17.5, "barrow_skeleton_2": 19.8 } n { "king:": 9, "king:heavy": 1, "barrow_skeleton_1": 3, "barrow_skeleton_2": 4 }
```

**test_db_barrow_king on b3b8bbb0: 32 of 35. The three reds say one thing, the same as the duels above: a raised guard still beats him.** "One who reads a fifth of the signs behind his shield" wins 6 of 6 (as often as not is wanted); the king who strikes at a standing guard as at anybody (BF6, planted) is beaten 6 of 6 as well, so here the new rule and the old one give the same; and BF5's planted paper guard, that stops nothing, wins too, so that plant catches nothing. The rest of BK5 is green, the guard's row too (6 blocked, 2 parried).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| duel2 a guard_up 0.2 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.2;react_jitter_s:0.1 --log=1 | PASS | 151 | 3.7 | 0 | - | b3b8bbb0 |
| duel2 b guard_up 0.35 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.35;react_jitter_s:0.1 | PASS | 154 | 3.7 | 0 | - | b3b8bbb0 |
| duel2 c guard_up 0.5 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.5;react_jitter_s:0.1 | PASS | 151 | 3.7 | 0 | - | b3b8bbb0 |
| duel2 d guard_up 0.2 held 3 | --games=out1n6 --readers=new --vary=1 --style=guard_up --more=read_tell:0.2;react_jitter_s:0.1 --shield=held:3 | PASS | 143 | 3.7 | 0 | - | b3b8bbb0 |
| test_db_barrow_king | - | RED (exit 1) | 291 | 3.9 | 0 | - | b3b8bbb0 |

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

duel2 d guard_up 0.2 held 3, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 46 s king 0% hero 49% phase 2 kit 2 king's { "blocked": 11, "guard_break": 3, "hit": 4, "dodged": 1 } hurt by { "king:": 78.5, "king:heavy": 9.5, "barrow_skeleton_1": 35.7, "barrow_skeleton_2": 17.4 } n { "king:": 11, "king:heavy": 4, "barrow_skeleton_1": 6, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 1: WON 47 s king 0% hero 62% phase 2 kit 2 king's { "blocked": 11, "guard_break": 3, "hit": 4, "parried": 1 } hurt by { "king:": 61.9, "king:heavy": 19.4, "barrow_skeleton_1": 11.7, "barrow_skeleton_2": 27.3, "barrow_skeleton_3": 8.0 } n { "king:": 10, "king:heavy": 5, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5, "barrow_skeleton_3": 1 }
DUEL game out1n6 reader new seed 2: WON 42 s king 0% hero 53% phase 2 kit 2 king's { "blocked": 8, "hit": 4, "parried": 1, "dodged": 1, "guard_break": 1 } hurt by { "king:": 64.1, "king:heavy": 7.2, "king:sweep": 20.5, "barrow_skeleton_1": 25.9, "barrow_skeleton_2": 19.8 } n { "king:": 8, "king:heavy": 3, "king:sweep": 1, "barrow_skeleton_1": 4, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 3: WON 41 s king 0% hero 80% phase 2 kit 2 king's { "blocked": 10, "hit": 3, "guard_break": 2, "parried": 1 } hurt by { "king:": 45.0, "king:heavy": 9.7, "king:sweep": 20.5, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 4.0, "barrow_skeleton_3": 15.8 } n { "king:": 8, "king:heavy": 4, "king:sweep": 1, "barrow_skeleton_1": 2, "barrow_skeleton_2": 2, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 4: WON 39 s king 0% hero 76% phase 2 kit 2 king's { "blocked": 9, "guard_break": 2, "hit": 3, "parried": 1 } hurt by { "king:": 41.0, "king:heavy": 7.0, "barrow_skeleton_1": 11.7, "barrow_skeleton_2": 28.1, "king:sweep": 26.5 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5, "king:sweep": 1 }
DUEL game out1n6 reader new seed 5: WON 41 s king 0% hero 67% phase 2 kit 2 king's { "blocked": 8, "dodged": 1, "hit": 4, "guard_break": 2, "parried": 2 } hurt by { "king:": 81.3, "king:heavy": 7.1, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 19.6 } n { "king:": 9, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 6: WON 41 s king 0% hero 67% phase 2 kit 2 king's { "blocked": 10, "guard_break": 2, "hit": 3, "dodged": 1 } hurt by { "king:": 42.4, "king:heavy": 7.0, "barrow_skeleton_1": 11.8, "barrow_skeleton_2": 35.8, "king:sweep": 26.5 } n { "king:": 9, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 6, "king:sweep": 1 }
DUEL game out1n6 reader new seed 8: WON 36 s king 0% hero 56% phase 2 kit 1 king's { "blocked": 10, "dodged": 1, "guard_break": 1, "hit": 2 } hurt by { "king:": 47.1, "king:heavy": 7.1, "barrow_skeleton_1": 24.3, "barrow_skeleton_2": 11.6 } n { "king:": 9, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 9: WON 40 s king 0% hero 52% phase 2 kit 1 king's { "blocked": 11, "dodged": 1, "guard_break": 2, "hit": 2 } hurt by { "king:": 46.0, "king:heavy": 9.6, "barrow_skeleton_1": 19.5, "barrow_skeleton_2": 18.5 } n { "king:": 9, "king:heavy": 4, "barrow_skeleton_1": 4, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 10: WON 46 s king 0% hero 66% phase 2 kit 2 king's { "blocked": 8, "guard_break": 3, "hit": 4, "parried": 2 } hurt by { "king:": 78.1, "king:heavy": 4.9, "barrow_skeleton_1": 27.8, "barrow_skeleton_2": 13.7 } n { "king:": 10, "king:heavy": 2, "barrow_skeleton_1": 5, "barrow_skeleton_2": 4 }
TABLE game out1n6 reader new won 10 of 10
```

test_db_barrow_king, the failing lines:
```
  [FAIL] BF5 planted: a guard that stops nothing does not beat him, and the row would be red -- won true, { "blocked": 10, "dodged": 5, "hit": 2, "parried": 2 }, boss 0%
  [FAIL] BK5 one who reads a fifth of the signs and stands behind his shield is beaten as often as not -- won 6 of 6
  [FAIL] BF6 planted: a king who strikes at a standing guard as at anybody is beaten by it nearly always -- won 6 of 6
SUMMARY: 32/35 PASS, 3 FAIL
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
  [PASS] BK5 beaten by one whose answer is the dodge: 59 s, 67% of his health left, 1 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "dodged": 14, "blocked": 2, "guard_break": 1, "hit": 3 }, flanged_mace
  [PASS] BK5 beaten by one whose answer is the guard: 35 s, 56% of his health left, 1 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "blocked": 6, "dodged": 3, "hit": 2, "parried": 2 }, flanged_mace
  [PASS] BK5 of his people never more than one fights at a time, though bones nobody broke get up again -- [1, 1, 1]
  [PASS] BK5 and by one who raises his guard only at the sign, half a second after it: 24 s, no more blocks than parries -- { "parried": 4, "blocked": 2, "guard_break": 1, "hit": 1 }
  [FAIL] BF5 planted: a guard that stops nothing does not beat him, and the row would be red -- won true, { "blocked": 10, "dodged": 5, "hit": 2, "parried": 2 }, boss 0%
  [FAIL] BK5 one who reads a fifth of the signs and stands behind his shield is beaten as often as not -- won 6 of 6
  [FAIL] BF6 planted: a king who strikes at a standing guard as at anybody is beaten by it nearly always -- won 6 of 6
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
SUMMARY: 32/35 PASS, 3 FAIL
```
