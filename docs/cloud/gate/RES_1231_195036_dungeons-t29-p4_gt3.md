# Result 1231_195036_dungeons-t29-p4_gt3 (FINAL, 19:58 UTC, by GT3)
- branch: claude/prod-dungeons-trial29-p4 @ a7cc01131; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```
TABLE game out1n6 reader new won 10 of 10   [a_guard_up_tell0.2]
TABLE game out1n6 reader new won 10 of 10   [b_guard_up_tell0.35]
TABLE game out1n6 reader new won 10 of 10   [c_guard_up_tell0.5]
TABLE game out1n6 reader new won 10 of 10   [d_guard_up_tell0.2_held1]
TABLE game out1n6 reader new won 10 of 10   [e_guard_up_tell0.35_held1]
TABLE game out1n6 reader new won 8 of 10   [f_dodge_tell0.35]
TABLE game out1n6 reader new won 9 of 10   [g_plain_reader_tell0.35]
```

**The shield still wins: 10 of 10 in all five rows (a to e), and with as much health left as before the rule (t23: 55 to 60 %). `held:1` changes nothing either.** The dodger at 0.35 wins 8 of 10 as before, the plain reader 9 of 10.

| run | won | different fights | seconds | king left | hero left |
|---|---|---|---|---|---|
| a_guard_up_tell0.2 | 10 of 10 | 10 | 45 (39 to 55) | 0 % | 64 % |
| b_guard_up_tell0.35 | 10 of 10 | 10 | 43 (36 to 51) | 0 % | 67 % |
| c_guard_up_tell0.5 | 10 of 10 | 10 | 40 (33 to 48) | 0 % | 68 % |
| d_guard_up_tell0.2_held1 | 10 of 10 | 10 | 50 (37 to 69) | 0 % | 64 % |
| e_guard_up_tell0.35_held1 | 10 of 10 | 10 | 48 (40 to 59) | 0 % | 68 % |
| f_dodge_tell0.35 | 8 of 10 | 10 | 42 (34 to 48) | 4 % | 39 % |
| g_plain_reader_tell0.35 | 9 of 10 | 10 | 45 (34 to 53) | 2 % | 30 % |

Per ten fights what became of the king's blows, and per fight what the hero lost to whom:

| run | blocked | guard broken | dodged | hit | parried | lost to his plain blows | to his heavy | to his sweep | to his people |
|---|---|---|---|---|---|---|---|---|---|
| a 0.2 | 99 | 32 | 17 | 20 | 5 | 41 | 4 | 7 | 43 |
| b 0.35 | 94 | 17 | 23 | 20 | 7 | 36 | 9 | 9 | 34 |
| c 0.5 | 92 | 7 | 31 | 18 | 4 | 35 | 8 | 7 | 37 |
| d 0.2, held 1 | 85 | 52 | 30 | 21 | 4 | 28 | 8 | 15 | 42 |
| e 0.35, held 1 | 75 | 31 | 42 | 21 | 6 | 21 | 9 | 23 | 44 |
| f dodge 0.35 | 1 | 1 | 58 | 64 | 0 | 84 | 28 | 7 | 71 |
| g plain reader 0.35 | 20 | 0 | 14 | 61 | 23 | 80 | 29 | 11 | 85 |

**Where it stays cheap (from the counts, nothing tried):**
- He who stands behind the shield takes two of the king's blows past his guard per fight, the dodger six. Eight to ten blows a fight end on the shield.
- **The broken guard costs next to nothing:** with `held:1` it breaks 52 times in ten fights and not one more blow lands (21 against 20). So the plain blow that should follow does not reach him; look at whether it is begun at all, and whether he is still in reach when it falls.
- **The sweep is stepped away from more often than it hits**, by one who reads a fifth of the signs as well as by one who reads half.
- With `held:1` the king trades plain blows for sweeps, and the sum he does comes out the same (51 against 52 a fight).

What would bite, then, is either the blow after the break landing, or the blocked blows themselves costing more (breath or health); the number of sweeps does not.

test_db_barrow_king: 32 of 35, the same three reds as on t28: a fifth of the signs behind his shield, 6 of 6; BF6 with it; and BF5, a guard that stops nothing beats him too. That last one is worth the first look: a paper guard should lose, and before t28 it did.

**Every line, whole, of the runs that have ended:**

a_guard_up_tell0.2
```
DUEL game out1n6 reader new seed 7: WON 55 s king 0% hero 78% phase 2 kit 2 king's { "blocked": 10, "guard_break": 4, "dodged": 2, "hit": 3, "parried": 1 } hurt by { "king:": 64.4, "king:heavy": 4.5, "barrow_skeleton_1": 31.8, "barrow_skeleton_2": 11.7 } n { "king:": 11, "king:heavy": 2, "barrow_skeleton_1": 7, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 1: WON 53 s king 0% hero 62% phase 2 kit 1 king's { "blocked": 11, "guard_break": 5, "hit": 1, "dodged": 2, "parried": 1 } hurt by { "king:": 29.8, "king:heavy": 4.5, "barrow_skeleton_1": 28.3, "barrow_skeleton_2": 9.5, "barrow_skeleton_3": 11.7 } n { "king:": 10, "king:heavy": 2, "barrow_skeleton_1": 5, "barrow_skeleton_2": 2, "barrow_skeleton_3": 3 }
DUEL game out1n6 reader new seed 2: WON 42 s king 0% hero 77% phase 2 kit 2 king's { "blocked": 9, "dodged": 1, "guard_break": 3, "hit": 3, "parried": 1 } hurt by { "king:": 53.7, "barrow_skeleton_1": 17.6, "barrow_skeleton_2": 39.9, "king:heavy": 2.4 } n { "king:": 11, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 3: WON 46 s king 0% hero 52% phase 2 kit 0 king's { "blocked": 11, "guard_break": 5, "dodged": 2 } hurt by { "king:": 11.2, "king:heavy": 7.1, "barrow_skeleton_1": 11.7, "barrow_skeleton_2": 8.3, "barrow_skeleton_3": 10.0 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 1, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 4: WON 45 s king 0% hero 49% phase 2 kit 1 king's { "blocked": 11, "dodged": 3, "guard_break": 3, "hit": 2 } hurt by { "king:": 49.8, "barrow_skeleton_1": 28.1, "barrow_skeleton_2": 15.8, "king:heavy": 2.5 } n { "king:": 12, "barrow_skeleton_1": 5, "barrow_skeleton_2": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 5: WON 42 s king 0% hero 82% phase 2 kit 1 king's { "blocked": 11, "guard_break": 3, "hit": 1, "dodged": 1 } hurt by { "king:": 12.2, "barrow_skeleton_1": 11.8, "king:sweep": 23.3, "barrow_skeleton_2": 11.6, "king:heavy": 4.9 } n { "king:": 9, "barrow_skeleton_1": 3, "king:sweep": 1, "barrow_skeleton_2": 3, "king:heavy": 2 }
DUEL game out1n6 reader new seed 6: WON 45 s king 0% hero 70% phase 2 kit 2 king's { "blocked": 9, "guard_break": 3, "dodged": 1, "hit": 4 } hurt by { "king:": 84.8, "barrow_skeleton_1": 19.9, "king:heavy": 2.5, "barrow_skeleton_2": 13.6 } n { "king:": 12, "barrow_skeleton_1": 4, "king:heavy": 1, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 8: WON 39 s king 0% hero 73% phase 2 kit 1 king's { "blocked": 7, "dodged": 2, "guard_break": 3, "hit": 1, "parried": 1 } hurt by { "king:": 27.2, "barrow_skeleton_1": 41.6, "barrow_skeleton_2": 4.0 } n { "king:": 8, "barrow_skeleton_1": 6, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 9: WON 46 s king 0% hero 51% phase 2 kit 2 king's { "blocked": 11, "dodged": 1, "hit": 3, "guard_break": 2 } hurt by { "king:": 50.8, "barrow_skeleton_1": 13.9, "king:sweep": 22.8, "barrow_skeleton_2": 46.8, "king:heavy": 5.0 } n { "king:": 11, "barrow_skeleton_1": 4, "king:sweep": 1, "barrow_skeleton_2": 6, "king:heavy": 2 }
DUEL game out1n6 reader new seed 10: WON 41 s king 0% hero 50% phase 2 kit 1 king's { "blocked": 9, "guard_break": 1, "dodged": 2, "hit": 2, "parried": 1 } hurt by { "king:": 28.2, "barrow_skeleton_1": 20.6, "barrow_skeleton_2": 19.1, "king:sweep": 25.5, "king:heavy": 2.6 } n { "king:": 9, "barrow_skeleton_1": 4, "barrow_skeleton_2": 4, "king:sweep": 1, "king:heavy": 1 }
TABLE game out1n6 reader new won 10 of 10
```

b_guard_up_tell0.35
```
DUEL game out1n6 reader new seed 7: WON 51 s king 0% hero 52% phase 2 kit 1 king's { "blocked": 11, "guard_break": 3, "dodged": 3, "hit": 2 } hurt by { "king:": 44.7, "king:heavy": 7.0, "barrow_skeleton_1": 31.8, "barrow_skeleton_2": 9.7 } n { "king:": 10, "king:heavy": 3, "barrow_skeleton_1": 7, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 1: WON 36 s king 0% hero 86% phase 2 kit 1 king's { "blocked": 9, "dodged": 4, "hit": 1 } hurt by { "king:": 31.0, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 9.6, "king:heavy": 2.5 } n { "king:": 9, "barrow_skeleton_1": 2, "barrow_skeleton_2": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 2: WON 41 s king 0% hero 56% phase 2 kit 1 king's { "blocked": 10, "dodged": 1, "guard_break": 3, "hit": 2, "parried": 1 } hurt by { "king:": 30.6, "barrow_skeleton_1": 19.6, "king:sweep": 22.4, "barrow_skeleton_2": 17.2 } n { "king:": 11, "barrow_skeleton_1": 4, "king:sweep": 1, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 3: WON 45 s king 0% hero 79% phase 2 kit 1 king's { "blocked": 9, "dodged": 2, "guard_break": 3, "parried": 2, "hit": 1 } hurt by { "king:": 30.7, "barrow_skeleton_1": 17.6, "barrow_skeleton_2": 3.8, "king:heavy": 2.6, "barrow_skeleton_3": 11.7 } n { "king:": 9, "barrow_skeleton_1": 3, "barrow_skeleton_2": 2, "king:heavy": 1, "barrow_skeleton_3": 3 }
DUEL game out1n6 reader new seed 4: WON 42 s king 0% hero 80% phase 2 kit 2 king's { "blocked": 7, "dodged": 3, "hit": 4, "parried": 1 } hurt by { "king:": 51.9, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 9.8, "king:heavy": 32.6 } n { "king:": 9, "barrow_skeleton_1": 2, "barrow_skeleton_2": 5, "king:heavy": 2 }
DUEL game out1n6 reader new seed 5: WON 42 s king 0% hero 82% phase 2 kit 1 king's { "blocked": 11, "guard_break": 3, "hit": 1, "dodged": 1 } hurt by { "king:": 12.2, "barrow_skeleton_1": 11.8, "king:sweep": 23.3, "barrow_skeleton_2": 11.6, "king:heavy": 4.9 } n { "king:": 9, "barrow_skeleton_1": 3, "king:sweep": 1, "barrow_skeleton_2": 3, "king:heavy": 2 }
DUEL game out1n6 reader new seed 6: WON 45 s king 0% hero 70% phase 2 kit 2 king's { "blocked": 9, "guard_break": 3, "dodged": 1, "hit": 4 } hurt by { "king:": 84.8, "barrow_skeleton_1": 19.9, "king:heavy": 2.5, "barrow_skeleton_2": 13.6 } n { "king:": 12, "barrow_skeleton_1": 4, "king:heavy": 1, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 8: WON 41 s king 0% hero 47% phase 2 kit 1 king's { "blocked": 8, "dodged": 3, "hit": 2, "parried": 1 } hurt by { "king:": 29.8, "barrow_skeleton_1": 24.3, "barrow_skeleton_2": 15.7, "king:heavy": 29.3 } n { "king:": 9, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: WON 47 s king 0% hero 69% phase 2 kit 1 king's { "blocked": 11, "dodged": 3, "hit": 1, "parried": 1, "guard_break": 1 } hurt by { "king:": 12.5, "barrow_skeleton_1": 13.9, "king:sweep": 22.8, "barrow_skeleton_2": 10.2, "king:heavy": 5.1, "barrow_skeleton_3": 11.8 } n { "king:": 9, "barrow_skeleton_1": 4, "king:sweep": 1, "barrow_skeleton_2": 2, "king:heavy": 2, "barrow_skeleton_3": 3 }
DUEL game out1n6 reader new seed 10: WON 41 s king 0% hero 50% phase 2 kit 1 king's { "blocked": 9, "guard_break": 1, "dodged": 2, "hit": 2, "parried": 1 } hurt by { "king:": 28.2, "barrow_skeleton_1": 20.6, "barrow_skeleton_2": 19.1, "king:sweep": 25.5, "king:heavy": 2.6 } n { "king:": 9, "barrow_skeleton_1": 4, "barrow_skeleton_2": 4, "king:sweep": 1, "king:heavy": 1 }
TABLE game out1n6 reader new won 10 of 10
```

c_guard_up_tell0.5
```
DUEL game out1n6 reader new seed 7: WON 38 s king 0% hero 71% phase 2 kit 2 king's { "blocked": 7, "dodged": 3, "hit": 3, "parried": 1 } hurt by { "king:": 65.3, "barrow_skeleton_1": 33.9, "barrow_skeleton_2": 17.7, "king:heavy": 2.4 } n { "king:": 9, "barrow_skeleton_1": 5, "barrow_skeleton_2": 3, "king:heavy": 1 }
DUEL game out1n6 reader new seed 1: WON 36 s king 0% hero 86% phase 2 kit 1 king's { "blocked": 9, "dodged": 4, "hit": 1 } hurt by { "king:": 31.0, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 9.6, "king:heavy": 2.5 } n { "king:": 9, "barrow_skeleton_1": 2, "barrow_skeleton_2": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 2: WON 41 s king 0% hero 52% phase 2 kit 2 king's { "blocked": 9, "dodged": 2, "guard_break": 1, "hit": 4 } hurt by { "king:": 47.8, "barrow_skeleton_1": 19.6, "king:sweep": 45.5, "barrow_skeleton_2": 23.0, "king:heavy": 2.6 } n { "king:": 10, "barrow_skeleton_1": 4, "king:sweep": 2, "barrow_skeleton_2": 3, "king:heavy": 1 }
DUEL game out1n6 reader new seed 3: WON 34 s king 0% hero 46% phase 2 kit 0 king's { "blocked": 9, "dodged": 3, "parried": 1 } hurt by { "king:": 11.1, "barrow_skeleton_1": 23.7, "barrow_skeleton_2": 17.1, "king:heavy": 2.4 } n { "king:": 8, "barrow_skeleton_1": 3, "barrow_skeleton_2": 3, "king:heavy": 1 }
DUEL game out1n6 reader new seed 4: WON 41 s king 0% hero 83% phase 2 kit 2 king's { "blocked": 6, "dodged": 3, "hit": 4, "parried": 1 } hurt by { "king:": 51.9, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 9.8, "king:heavy": 30.0 } n { "king:": 9, "barrow_skeleton_1": 2, "barrow_skeleton_2": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 5: WON 46 s king 0% hero 84% phase 2 kit 1 king's { "blocked": 12, "guard_break": 3, "dodged": 3, "hit": 1 } hurt by { "king:": 35.5, "barrow_skeleton_1": 11.8, "barrow_skeleton_2": 3.8, "barrow_skeleton_3": 8.1, "king:heavy": 2.5 } n { "king:": 12, "barrow_skeleton_1": 3, "barrow_skeleton_2": 2, "barrow_skeleton_3": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 6: WON 48 s king 0% hero 75% phase 2 kit 2 king's { "blocked": 12, "guard_break": 1, "dodged": 4, "hit": 2 } hurt by { "king:": 34.5, "barrow_skeleton_1": 29.8, "barrow_skeleton_2": 23.8, "king:sweep": 27.6 } n { "king:": 13, "barrow_skeleton_1": 6, "barrow_skeleton_2": 3, "king:sweep": 1 }
DUEL game out1n6 reader new seed 8: WON 41 s king 0% hero 47% phase 2 kit 1 king's { "blocked": 8, "dodged": 3, "hit": 2, "parried": 1 } hurt by { "king:": 29.8, "barrow_skeleton_1": 24.3, "barrow_skeleton_2": 15.7, "king:heavy": 29.3 } n { "king:": 9, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: WON 39 s king 0% hero 86% phase 2 kit 1 king's { "blocked": 10, "dodged": 3, "hit": 1, "guard_break": 1 } hurt by { "king:": 30.9, "barrow_skeleton_1": 13.9, "barrow_skeleton_2": 9.5, "king:heavy": 5.0 } n { "king:": 9, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2, "king:heavy": 2 }
DUEL game out1n6 reader new seed 10: WON 33 s king 0% hero 46% phase 2 kit 0 king's { "blocked": 10, "dodged": 3, "guard_break": 1 } hurt by { "king:": 13.9, "barrow_skeleton_1": 40.1 } n { "king:": 10, "barrow_skeleton_1": 5 }
TABLE game out1n6 reader new won 10 of 10
```

d_guard_up_tell0.2_held1
```
DUEL game out1n6 reader new seed 7: WON 50 s king 0% hero 56% phase 2 kit 1 king's { "blocked": 9, "guard_break": 7, "hit": 2, "dodged": 2 } hurt by { "king:": 27.9, "barrow_skeleton_1": 32.2, "king:sweep": 23.3, "king:heavy": 2.4, "barrow_skeleton_2": 4.0 } n { "king:": 9, "barrow_skeleton_1": 4, "king:sweep": 1, "king:heavy": 1, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 1: WON 42 s king 0% hero 54% phase 2 kit 0 king's { "blocked": 7, "guard_break": 2, "dodged": 5, "hit": 1 } hurt by { "king:": 7.0, "king:heavy": 14.2, "barrow_skeleton_1": 11.7, "barrow_skeleton_2": 14.2 } n { "king:": 5, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 2: WON 37 s king 0% hero 77% phase 2 kit 1 king's { "blocked": 6, "guard_break": 2, "hit": 2, "dodged": 4 } hurt by { "king:": 14.3, "king:sweep": 20.5, "barrow_skeleton_1": 15.4, "barrow_skeleton_2": 18.0 } n { "king:": 7, "king:sweep": 1, "barrow_skeleton_1": 2, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 3: WON 53 s king 0% hero 57% phase 2 kit 1 king's { "blocked": 10, "dodged": 2, "guard_break": 8, "hit": 1 } hurt by { "king:": 31.1, "king:heavy": 4.8, "barrow_skeleton_1": 17.6, "barrow_skeleton_2": 25.8, "barrow_skeleton_3": 9.7 } n { "king:": 9, "king:heavy": 2, "barrow_skeleton_1": 3, "barrow_skeleton_2": 4, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 4: WON 64 s king 0% hero 67% phase 2 kit 1 king's { "blocked": 12, "guard_break": 12, "dodged": 1, "hit": 1, "parried": 1 } hurt by { "king:": 34.9, "barrow_skeleton_1": 11.7, "barrow_skeleton_2": 9.8, "barrow_skeleton_3": 19.6, "king:heavy": 2.4 } n { "king:": 12, "barrow_skeleton_1": 3, "barrow_skeleton_2": 2, "barrow_skeleton_3": 4, "king:heavy": 1 }
DUEL game out1n6 reader new seed 5: WON 41 s king 0% hero 80% phase 2 kit 2 king's { "blocked": 6, "dodged": 5, "hit": 2, "parried": 1 } hurt by { "king:": 24.2, "king:heavy": 32.1, "barrow_skeleton_1": 25.6, "barrow_skeleton_2": 28.5 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 4, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 6: WON 48 s king 0% hero 66% phase 2 kit 1 king's { "blocked": 8, "dodged": 2, "guard_break": 5, "hit": 2, "parried": 1 } hurt by { "king:": 44.7, "king:heavy": 4.8, "barrow_skeleton_1": 19.6, "barrow_skeleton_2": 10.1 } n { "king:": 8, "king:heavy": 2, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 8: WON 43 s king 0% hero 59% phase 2 kit 1 king's { "blocked": 6, "hit": 2, "dodged": 4, "parried": 1, "guard_break": 2 } hurt by { "king:": 11.8, "king:sweep": 20.5, "king:heavy": 4.6, "barrow_skeleton_1": 24.3, "barrow_skeleton_2": 25.0 } n { "king:": 5, "king:sweep": 1, "king:heavy": 2, "barrow_skeleton_1": 3, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 9: WON 53 s king 0% hero 60% phase 2 kit 3 king's { "blocked": 9, "hit": 5, "dodged": 3, "guard_break": 3 } hurt by { "king:": 32.0, "king:sweep": 70.2, "king:heavy": 4.9, "barrow_skeleton_1": 11.8, "barrow_skeleton_2": 15.8, "barrow_skeleton_3": 15.9 } n { "king:": 9, "king:sweep": 3, "king:heavy": 2, "barrow_skeleton_1": 3, "barrow_skeleton_2": 2, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 10: WON 69 s king 0% hero 59% phase 2 kit 2 king's { "blocked": 12, "hit": 3, "guard_break": 11, "dodged": 2 } hurt by { "king:": 50.9, "king:sweep": 20.0, "king:heavy": 7.2, "barrow_skeleton_1": 11.8, "barrow_skeleton_2": 8.3, "barrow_skeleton_3": 33.0 } n { "king:": 11, "king:sweep": 1, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 1, "barrow_skeleton_3": 5 }
TABLE game out1n6 reader new won 10 of 10
```

e_guard_up_tell0.35_held1
```
DUEL game out1n6 reader new seed 7: WON 46 s king 0% hero 65% phase 2 kit 1 king's { "blocked": 8, "dodged": 6, "hit": 1, "guard_break": 2 } hurt by { "king:": 25.6, "king:heavy": 4.8, "barrow_skeleton_1": 33.9, "barrow_skeleton_2": 15.9 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 5, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 1: WON 42 s king 0% hero 54% phase 2 kit 0 king's { "blocked": 7, "guard_break": 2, "dodged": 5, "hit": 1 } hurt by { "king:": 7.0, "king:heavy": 14.2, "barrow_skeleton_1": 11.7, "barrow_skeleton_2": 14.2 } n { "king:": 5, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 2: WON 54 s king 0% hero 58% phase 2 kit 3 king's { "blocked": 8, "dodged": 3, "guard_break": 4, "hit": 4, "parried": 1 } hurt by { "king:": 8.7, "king:heavy": 14.9, "barrow_skeleton_1": 17.7, "king:sweep": 75.9, "barrow_skeleton_2": 27.3, "barrow_skeleton_3": 7.7 } n { "king:": 6, "king:heavy": 3, "barrow_skeleton_1": 3, "king:sweep": 3, "barrow_skeleton_2": 5, "barrow_skeleton_3": 1 }
DUEL game out1n6 reader new seed 3: WON 49 s king 0% hero 89% phase 2 kit 2 king's { "blocked": 8, "dodged": 2, "guard_break": 6, "hit": 2, "parried": 1 } hurt by { "king:": 26.9, "king:heavy": 2.3, "barrow_skeleton_1": 17.6, "barrow_skeleton_2": 28.2, "king:sweep": 26.7 } n { "king:": 8, "king:heavy": 1, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5, "king:sweep": 1 }
DUEL game out1n6 reader new seed 4: WON 46 s king 0% hero 72% phase 2 kit 1 king's { "blocked": 9, "guard_break": 3, "dodged": 5, "hit": 1 } hurt by { "king:": 11.5, "barrow_skeleton_1": 11.7, "barrow_skeleton_2": 20.5, "king:sweep": 27.5, "king:heavy": 2.4 } n { "king:": 8, "barrow_skeleton_1": 3, "barrow_skeleton_2": 4, "king:sweep": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 5: WON 41 s king 0% hero 80% phase 2 kit 2 king's { "blocked": 6, "dodged": 5, "hit": 2, "parried": 1 } hurt by { "king:": 24.2, "king:heavy": 32.1, "barrow_skeleton_1": 25.6, "barrow_skeleton_2": 28.5 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 4, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 6: WON 52 s king 0% hero 76% phase 2 kit 2 king's { "blocked": 7, "dodged": 4, "hit": 3, "guard_break": 4, "parried": 1 } hurt by { "king:": 42.5, "king:heavy": 4.7, "king:sweep": 20.4, "barrow_skeleton_1": 19.5, "barrow_skeleton_2": 17.8, "barrow_skeleton_3": 9.8 } n { "king:": 7, "king:heavy": 2, "king:sweep": 1, "barrow_skeleton_1": 4, "barrow_skeleton_2": 3, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 8: WON 40 s king 0% hero 61% phase 2 kit 1 king's { "blocked": 5, "hit": 2, "dodged": 5, "parried": 1 } hurt by { "king:": 10.3, "king:sweep": 20.5, "king:heavy": 4.6, "barrow_skeleton_1": 24.3, "barrow_skeleton_2": 25.0 } n { "king:": 4, "king:sweep": 1, "king:heavy": 2, "barrow_skeleton_1": 3, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 9: WON 50 s king 0% hero 75% phase 2 kit 2 king's { "blocked": 7, "hit": 3, "dodged": 4, "guard_break": 2, "parried": 1 } hurt by { "king:": 23.6, "king:sweep": 43.1, "king:heavy": 4.8, "barrow_skeleton_1": 11.8, "barrow_skeleton_2": 27.8, "barrow_skeleton_3": 3.9 } n { "king:": 6, "king:sweep": 2, "king:heavy": 2, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 10: WON 59 s king 0% hero 50% phase 2 kit 1 king's { "blocked": 10, "hit": 2, "guard_break": 8, "dodged": 3 } hurt by { "king:": 26.4, "king:sweep": 20.0, "king:heavy": 7.2, "barrow_skeleton_1": 11.8, "barrow_skeleton_2": 8.3, "barrow_skeleton_3": 21.9 } n { "king:": 8, "king:sweep": 1, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 1, "barrow_skeleton_3": 5 }
TABLE game out1n6 reader new won 10 of 10
```

f_dodge_tell0.35
```
DUEL game out1n6 reader new seed 7: dead 39 s king 24% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 4 } hurt by { "king:": 79.6, "king:heavy": 57.9, "barrow_skeleton_1": 90.1, "king:sweep": 22.4 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 11, "king:sweep": 1 }
DUEL game out1n6 reader new seed 1: WON 43 s king 0% hero 56% phase 2 kit 3 king's { "hit": 5, "dodged": 7 } hurt by { "king:": 62.0, "king:heavy": 28.8, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 48.1 } n { "king:": 4, "king:heavy": 1, "barrow_skeleton_1": 2, "barrow_skeleton_2": 6 }
DUEL game out1n6 reader new seed 2: WON 44 s king 0% hero 56% phase 2 kit 5 king's { "hit": 7, "dodged": 5, "blocked": 1 } hurt by { "king:": 98.2, "king:sweep": 22.4, "barrow_skeleton_1": 74.0 } n { "king:": 7, "king:sweep": 1, "barrow_skeleton_1": 10 }
DUEL game out1n6 reader new seed 3: WON 47 s king 0% hero 11% phase 2 kit 5 king's { "dodged": 4, "hit": 8, "guard_break": 1 } hurt by { "king:": 83.6, "king:heavy": 83.2, "barrow_skeleton_1": 72.5 } n { "king:": 5, "king:heavy": 3, "barrow_skeleton_1": 10 }
DUEL game out1n6 reader new seed 4: WON 37 s king 0% hero 63% phase 2 kit 2 king's { "dodged": 7, "hit": 5 } hurt by { "king:": 86.4, "barrow_skeleton_1": 41.4 } n { "king:": 5, "barrow_skeleton_1": 6 }
DUEL game out1n6 reader new seed 5: WON 41 s king 0% hero 82% phase 2 kit 2 king's { "dodged": 10, "hit": 3, "missed": 1 } hurt by { "king:": 30.9, "king:heavy": 30.0, "barrow_skeleton_1": 16.2, "barrow_skeleton_2": 31.9 } n { "king:": 2, "king:heavy": 1, "barrow_skeleton_1": 2, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 6: dead 43 s king 19% hero 0% phase 2 kit 5 king's { "hit": 9, "dodged": 4 } hurt by { "king:": 114.8, "king:heavy": 53.8, "barrow_skeleton_1": 7.9, "barrow_skeleton_2": 73.8 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 1, "barrow_skeleton_2": 9 }
DUEL game out1n6 reader new seed 8: WON 48 s king 0% hero 51% phase 2 kit 5 king's { "hit": 6, "dodged": 6 } hurt by { "king:": 96.4, "barrow_skeleton_1": 103.1 } n { "king:": 6, "barrow_skeleton_1": 13 }
DUEL game out1n6 reader new seed 9: WON 34 s king 0% hero 53% phase 2 kit 2 king's { "hit": 6, "dodged": 5 } hurt by { "king:": 83.5, "barrow_skeleton_1": 31.8, "king:sweep": 22.4 } n { "king:": 5, "barrow_skeleton_1": 4, "king:sweep": 1 }
DUEL game out1n6 reader new seed 10: WON 47 s king 0% hero 15% phase 2 kit 5 king's { "hit": 7, "dodged": 6 } hurt by { "king:": 102.9, "barrow_skeleton_1": 23.4, "king:heavy": 29.7, "barrow_skeleton_2": 79.8 } n { "king:": 6, "barrow_skeleton_1": 3, "king:heavy": 1, "barrow_skeleton_2": 10 }
TABLE game out1n6 reader new won 8 of 10
```

g_plain_reader_tell0.35
```
DUEL game out1n6 reader new seed 7: WON 49 s king 0% hero 35% phase 2 kit 5 king's { "hit": 5, "dodged": 1, "blocked": 3, "parried": 2 } hurt by { "king:": 51.6, "king:heavy": 4.8, "barrow_skeleton_1": 112.5, "king:sweep": 46.2 } n { "king:": 4, "king:heavy": 2, "barrow_skeleton_1": 14, "king:sweep": 2 }
DUEL game out1n6 reader new seed 1: dead 40 s king 19% hero 0% phase 2 kit 5 king's { "hit": 10, "blocked": 1, "dodged": 3, "downed": 1 } hurt by { "king:": 131.2, "king:heavy": 46.4, "barrow_skeleton_1": 15.7, "king:sweep": 22.5, "barrow_skeleton_2": 34.1 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 2, "king:sweep": 1, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 2: WON 47 s king 0% hero 6% phase 2 kit 5 king's { "hit": 8, "parried": 2, "blocked": 2, "dodged": 1 } hurt by { "king:": 120.6, "king:heavy": 34.8, "barrow_skeleton_1": 88.7 } n { "king:": 7, "king:heavy": 3, "barrow_skeleton_1": 11 }
DUEL game out1n6 reader new seed 3: WON 34 s king 0% hero 48% phase 2 kit 4 king's { "parried": 3, "hit": 6, "blocked": 1 } hurt by { "king:": 69.5, "king:heavy": 62.1, "barrow_skeleton_1": 50.6 } n { "king:": 4, "king:heavy": 3, "barrow_skeleton_1": 7 }
DUEL game out1n6 reader new seed 4: WON 43 s king 0% hero 45% phase 2 kit 2 king's { "parried": 4, "hit": 4, "blocked": 1, "dodged": 2 } hurt by { "king:": 67.1, "king:heavy": 2.2, "barrow_skeleton_1": 76.3 } n { "king:": 4, "king:heavy": 1, "barrow_skeleton_1": 11 }
DUEL game out1n6 reader new seed 5: WON 34 s king 0% hero 58% phase 2 kit 2 king's { "parried": 4, "hit": 4, "blocked": 2 } hurt by { "king:": 50.5, "king:heavy": 34.8, "barrow_skeleton_1": 23.3, "barrow_skeleton_2": 24.3 } n { "king:": 3, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 6: WON 53 s king 0% hero 22% phase 2 kit 5 king's { "hit": 6, "dodged": 3, "parried": 1, "blocked": 1 } hurt by { "king:": 77.4, "king:heavy": 29.7, "barrow_skeleton_1": 121.7 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 16 }
DUEL game out1n6 reader new seed 8: WON 50 s king 0% hero 52% phase 2 kit 5 king's { "hit": 4, "parried": 3, "blocked": 3, "dodged": 1 } hurt by { "king:": 50.4, "king:heavy": 4.7, "king:sweep": 22.8, "barrow_skeleton_1": 121.1 } n { "king:": 4, "king:heavy": 2, "king:sweep": 1, "barrow_skeleton_1": 15 }
DUEL game out1n6 reader new seed 9: WON 49 s king 0% hero 3% phase 2 kit 5 king's { "hit": 7, "blocked": 4, "dodged": 1, "parried": 2 } hurt by { "king:": 102.7, "king:heavy": 7.3, "barrow_skeleton_1": 113.9, "king:sweep": 23.3 } n { "king:": 7, "king:heavy": 3, "barrow_skeleton_1": 15, "king:sweep": 1 }
DUEL game out1n6 reader new seed 10: WON 48 s king 0% hero 34% phase 2 kit 5 king's { "hit": 7, "parried": 2, "missed": 1, "dodged": 2, "blocked": 2 } hurt by { "king:": 84.0, "king:heavy": 61.8, "barrow_skeleton_1": 8.2, "barrow_skeleton_2": 62.8 } n { "king:": 5, "king:heavy": 4, "barrow_skeleton_1": 1, "barrow_skeleton_2": 8 }
TABLE game out1n6 reader new won 9 of 10
```

test_db_barrow_king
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
  [PASS] BK5 beaten by one whose answer is the dodge: 49 s, 59% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "dodged": 14, "blocked": 1, "guard_break": 1, "hit": 1 }, flanged_mace
  [PASS] BK5 beaten by one whose answer is the guard: 35 s, 56% of his health left, 1 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "blocked": 6, "dodged": 3, "hit": 2, "parried": 2 }, flanged_mace
  [PASS] BK5 of his people never more than one fights at a time, though bones nobody broke get up again -- [1, 1, 1]
  [PASS] BK5 and by one who raises his guard only at the sign, half a second after it: 25 s, no more blocks than parries -- { "parried": 5, "blocked": 2, "guard_break": 1 }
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

7 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| a_guard_up_tell0.2 | PASS | 77 | 3.7 | 2 |
| b_guard_up_tell0.35 | PASS | 78 | 3.7 | 2 |
| c_guard_up_tell0.5 | PASS | 77 | 3.7 | 2 |
| d_guard_up_tell0.2_held1 | PASS | 81 | 3.7 | 2 |
| e_guard_up_tell0.35_held1 | PASS | 81 | 3.7 | 2 |
| f_dodge_tell0.35 | PASS | 76 | 3.7 | 2 |
| g_plain_reader_tell0.35 | PASS | 73 | 3.7 | 2 |
| test_db_barrow_king | **red** | 148 | 3.9 | 2 |

test_db_barrow_king:
```
  [FAIL] BF5 planted: a guard that stops nothing does not beat him, and the row would be red -- won true, { "blocked": 10, "dodged": 5, "hit": 2, "parried": 2 }, boss 0%
  [FAIL] BK5 one who reads a fifth of the signs and stands behind his shield is beaten as often as not -- won 6 of 6
  [FAIL] BF6 planted: a king who strikes at a standing guard as at anybody is beaten by it nearly always -- won 6 of 6
SUMMARY: 32/35 PASS, 3 FAIL
```
