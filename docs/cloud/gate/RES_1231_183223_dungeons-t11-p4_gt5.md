# Result 1231_183223_dungeons-t11-p4_gt5 (partial, 18:37 UTC, by GT5; 1 of 6)
- taken by GT5, 2026-12-31 18:32 UTC; taken: test_db_barrow_king, test_db_barrow_e2e and part b (duel2.gd, four styles); parts a (pause3), c and d (king_film) are FREE
- claude/prod-dungeons-trial11-p4 @ b21b8d14; Godot 4.8-beta5 Linux headless (no GPU)

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| duel2_dodge | exit 0 | 153 | 3.7 | 0 | 0 |

Still to come: test_db_barrow_king, test_db_barrow_e2e, duel2_half_the_signs, duel2_a_third_of_the_signs, duel2_steps_out

### duel2_dodge: 22 lines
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
```
