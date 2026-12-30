# Result 1230_200915_dungeons-duel_gt3 (final, 20:18 UTC, by GT3)
- branch: claude/prod-dungeons-duel @ c51369ff0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```
TABLE game old reader old won 4 of 10
TABLE game old reader new won 4 of 10
TABLE game new reader old won 0 of 10
TABLE game new reader new won 0 of 10
TABLE game apart reader new won 0 of 10
TABLE game plain reader new won 5 of 10
```

**It is one rule: `blows_apart_s` 0.6.** With it alone (`apart`) the dodger wins 0 of 10; with `plain_min_s` 0.7 alone (`plain`) 5 of 10, no worse than the old game's 4. (Those two runs are mine, not asked for, with the new reader.)

**What it may do, by reading the blows, not tried further:** two blows from two sides may not land together, so his three rowers' blows are spread out one after another, one every 0.6 to 1 s. A roll or a guard that met two or three at once before now meets one, and he has hardly a moment to strike the king: the fights last longer and the king keeps 4 to 34 % of his life.

**The switch "old, old" is f777cb9e0 to the second:** seeds 7, 1, 2, 3, 4 and 5 end as they did on f777cb9e0 itself (RES_1230_195101_dungeons-bk5n_gt3: 76, 92, 112, 100, 90 and 80 s, the same dead and the same winners). **But ten seeds are few:** that game and that reader win 4 of 10 here and 7 of 10 with my last four seeds (11, 19, 23, 42 in place of 6, 8, 9, 10); over all fourteen seeds it is 7 of 14.

**It is the game, not the reader.** With the new rules for blows (`plain_min_s` 0.7, `blows_apart_s` 0.6) he wins none of ten with the old reader; with the old rules four of ten with either reader.

`new, new` is 373f2e84e9 to the second (seeds 7, 1, 2, 3, 4 and 5: 132, 143, 92, 105, 82 and 109 s). So those two rules are the whole difference between the two previews in this fight; the king's guard and his going round play no part in it.

**Every line, whole:**

```
DUEL game old reader old seed 7: dead 76 s king 20% hero 0% phase 2 kit 5 king's { "dodged": 7, "hit": 2 } hurt by { "king:heavy": 59.9, "barrow_skeleton_3": 59.7, "barrow_skeleton_1": 66.3, "barrow_skeleton_2": 64.3 } n { "king:heavy": 2, "barrow_skeleton_3": 11, "barrow_skeleton_1": 9, "barrow_skeleton_2": 11 }
DUEL game old reader old seed 1: WON 92 s king 0% hero 12% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_3": 107.9, "barrow_skeleton_2": 78.0, "barrow_skeleton_1": 52.1 } n { "barrow_skeleton_3": 15, "barrow_skeleton_2": 12, "barrow_skeleton_1": 8 }
DUEL game old reader old seed 2: WON 112 s king 0% hero 0% phase 2 kit 5 king's { "dodged": 7, "hit": 1 } hurt by { "king:": 14.7, "barrow_skeleton_3": 83.1, "barrow_skeleton_2": 75.5, "barrow_skeleton_1": 76.3 } n { "king:": 1, "barrow_skeleton_3": 12, "barrow_skeleton_2": 10, "barrow_skeleton_1": 11 }
DUEL game old reader old seed 3: WON 100 s king 0% hero 5% phase 2 kit 5 king's { "dodged": 10 } hurt by { "barrow_skeleton_2": 72.9, "barrow_skeleton_3": 100.0, "barrow_skeleton_1": 72.3 } n { "barrow_skeleton_2": 10, "barrow_skeleton_3": 15, "barrow_skeleton_1": 12 }
DUEL game old reader old seed 4: dead 90 s king 4% hero 0% phase 2 kit 5 king's { "dodged": 7, "hit": 1 } hurt by { "barrow_skeleton_2": 55.6, "barrow_skeleton_1": 90.1, "barrow_skeleton_3": 74.4, "king:heavy": 30.0 } n { "barrow_skeleton_2": 9, "barrow_skeleton_1": 13, "barrow_skeleton_3": 10, "king:heavy": 1 }
DUEL game old reader old seed 5: WON 80 s king 0% hero 33% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_3": 83.1, "barrow_skeleton_1": 76.3, "barrow_skeleton_2": 56.8 } n { "barrow_skeleton_3": 12, "barrow_skeleton_1": 11, "barrow_skeleton_2": 7 }
DUEL game old reader old seed 6: dead 122 s king 6% hero 0% phase 2 kit 5 king's { "dodged": 8 } hurt by { "barrow_skeleton_2": 82.1, "barrow_skeleton_3": 74.3, "barrow_skeleton_1": 93.5 } n { "barrow_skeleton_2": 11, "barrow_skeleton_3": 13, "barrow_skeleton_1": 16 }
DUEL game old reader old seed 8: dead 72 s king 19% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_2": 94.7, "barrow_skeleton_1": 83.7, "barrow_skeleton_3": 71.6 } n { "barrow_skeleton_2": 14, "barrow_skeleton_1": 12, "barrow_skeleton_3": 9 }
DUEL game old reader old seed 9: dead 86 s king 16% hero 0% phase 2 kit 5 king's { "dodged": 8, "hit": 1 } hurt by { "barrow_skeleton_2": 75.7, "barrow_skeleton_3": 119.4, "barrow_skeleton_1": 31.4, "king:sweep": 23.6 } n { "barrow_skeleton_2": 11, "barrow_skeleton_3": 18, "barrow_skeleton_1": 7, "king:sweep": 1 }
DUEL game old reader old seed 10: dead 85 s king 3% hero 0% phase 2 kit 5 king's { "dodged": 7, "hit": 1 } hurt by { "king:": 17.5, "barrow_skeleton_3": 66.5, "barrow_skeleton_2": 87.8, "barrow_skeleton_1": 78.2 } n { "king:": 1, "barrow_skeleton_3": 10, "barrow_skeleton_2": 11, "barrow_skeleton_1": 10 }
TABLE game old reader old won 4 of 10
DUEL game old reader new seed 7: dead 104 s king 18% hero 0% phase 2 kit 5 king's { "dodged": 8 } hurt by { "barrow_skeleton_2": 114.5, "barrow_skeleton_3": 67.2, "barrow_skeleton_1": 68.4 } n { "barrow_skeleton_2": 14, "barrow_skeleton_3": 8, "barrow_skeleton_1": 8 }
DUEL game old reader new seed 1: dead 102 s king 9% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_3": 80.0, "barrow_skeleton_1": 76.5, "barrow_skeleton_2": 93.5 } n { "barrow_skeleton_3": 10, "barrow_skeleton_1": 10, "barrow_skeleton_2": 11 }
DUEL game old reader new seed 2: dead 133 s king 0% hero 0% phase 2 kit 5 king's { "dodged": 5, "hit": 1, "downed": 1 } hurt by { "king:": 35.1, "barrow_skeleton_3": 78.8, "barrow_skeleton_2": 83.3, "barrow_skeleton_1": 53.1 } n { "king:": 2, "barrow_skeleton_3": 10, "barrow_skeleton_2": 11, "barrow_skeleton_1": 7 }
DUEL game old reader new seed 3: WON 87 s king 0% hero 38% phase 2 kit 5 king's { "dodged": 8 } hurt by { "barrow_skeleton_2": 76.8, "barrow_skeleton_3": 62.5, "barrow_skeleton_1": 72.5 } n { "barrow_skeleton_2": 11, "barrow_skeleton_3": 8, "barrow_skeleton_1": 9 }
DUEL game old reader new seed 4: dead 72 s king 6% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_2": 97.0, "barrow_skeleton_3": 70.5, "barrow_skeleton_1": 82.5 } n { "barrow_skeleton_2": 11, "barrow_skeleton_3": 10, "barrow_skeleton_1": 9 }
DUEL game old reader new seed 5: dead 67 s king 7% hero 0% phase 2 kit 5 king's { "dodged": 6 } hurt by { "barrow_skeleton_3": 90.3, "barrow_skeleton_1": 68.7, "barrow_skeleton_2": 91.0 } n { "barrow_skeleton_3": 12, "barrow_skeleton_1": 8, "barrow_skeleton_2": 12 }
DUEL game old reader new seed 6: WON 69 s king 0% hero 57% phase 2 kit 4 king's { "dodged": 8 } hurt by { "barrow_skeleton_2": 66.9, "barrow_skeleton_3": 66.1, "barrow_skeleton_1": 40.0 } n { "barrow_skeleton_2": 9, "barrow_skeleton_3": 9, "barrow_skeleton_1": 5 }
DUEL game old reader new seed 8: WON 97 s king 0% hero 53% phase 2 kit 5 king's { "dodged": 8 } hurt by { "barrow_skeleton_2": 67.5, "barrow_skeleton_3": 57.3, "barrow_skeleton_1": 71.5 } n { "barrow_skeleton_2": 10, "barrow_skeleton_3": 8, "barrow_skeleton_1": 9 }
DUEL game old reader new seed 9: dead 58 s king 2% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_2": 99.1, "barrow_skeleton_1": 79.8, "barrow_skeleton_3": 71.4 } n { "barrow_skeleton_2": 14, "barrow_skeleton_1": 10, "barrow_skeleton_3": 9 }
DUEL game old reader new seed 10: WON 62 s king 0% hero 22% phase 2 kit 5 king's { "dodged": 6, "hit": 1 } hurt by { "king:": 17.5, "barrow_skeleton_2": 72.2, "barrow_skeleton_1": 39.6, "barrow_skeleton_3": 97.9 } n { "king:": 1, "barrow_skeleton_2": 9, "barrow_skeleton_1": 5, "barrow_skeleton_3": 13 }
TABLE game old reader new won 4 of 10
DUEL game new reader old seed 7: dead 97 s king 40% hero 0% phase 1 kit 5 king's { "dodged": 8, "hit": 1 } hurt by { "king:heavy": 29.9, "barrow_skeleton_2": 90.8, "barrow_skeleton_3": 51.9, "barrow_skeleton_1": 77.6 } n { "king:heavy": 1, "barrow_skeleton_2": 21, "barrow_skeleton_3": 11, "barrow_skeleton_1": 12 }
DUEL game new reader old seed 1: dead 92 s king 25% hero 0% phase 2 kit 5 king's { "dodged": 6 } hurt by { "barrow_skeleton_2": 83.5, "barrow_skeleton_1": 87.4, "barrow_skeleton_3": 79.2 } n { "barrow_skeleton_2": 12, "barrow_skeleton_1": 17, "barrow_skeleton_3": 15 }
DUEL game new reader old seed 2: dead 82 s king 21% hero 0% phase 2 kit 5 king's { "dodged": 5, "hit": 1, "parried": 1 } hurt by { "king:": 14.7, "barrow_skeleton_2": 75.9, "barrow_skeleton_3": 77.2, "barrow_skeleton_1": 82.5 } n { "king:": 1, "barrow_skeleton_2": 11, "barrow_skeleton_3": 15, "barrow_skeleton_1": 13 }
DUEL game new reader old seed 3: dead 96 s king 29% hero 0% phase 2 kit 5 king's { "dodged": 8 } hurt by { "barrow_skeleton_2": 104.9, "barrow_skeleton_3": 85.8, "barrow_skeleton_1": 59.6 } n { "barrow_skeleton_2": 14, "barrow_skeleton_3": 19, "barrow_skeleton_1": 15 }
DUEL game new reader old seed 4: dead 82 s king 21% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_2": 70.2, "barrow_skeleton_1": 89.1, "barrow_skeleton_3": 90.8 } n { "barrow_skeleton_2": 15, "barrow_skeleton_1": 13, "barrow_skeleton_3": 13 }
DUEL game new reader old seed 5: dead 77 s king 7% hero 0% phase 2 kit 5 king's { "dodged": 6 } hurt by { "barrow_skeleton_1": 104.8, "barrow_skeleton_3": 92.0, "barrow_skeleton_2": 53.6 } n { "barrow_skeleton_1": 18, "barrow_skeleton_3": 14, "barrow_skeleton_2": 9 }
DUEL game new reader old seed 6: dead 108 s king 36% hero 0% phase 1 kit 5 king's { "dodged": 6 } hurt by { "barrow_skeleton_2": 109.8, "barrow_skeleton_1": 84.8, "barrow_skeleton_3": 55.5 } n { "barrow_skeleton_2": 25, "barrow_skeleton_1": 16, "barrow_skeleton_3": 10 }
DUEL game new reader old seed 8: dead 82 s king 32% hero 0% phase 2 kit 5 king's { "dodged": 8, "downed": 1 } hurt by { "barrow_skeleton_2": 84.8, "barrow_skeleton_1": 67.6, "barrow_skeleton_3": 73.7, "king:heavy": 23.9 } n { "barrow_skeleton_2": 16, "barrow_skeleton_1": 10, "barrow_skeleton_3": 13, "king:heavy": 1 }
DUEL game new reader old seed 9: dead 83 s king 29% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_2": 95.0, "barrow_skeleton_1": 102.9, "barrow_skeleton_3": 52.3 } n { "barrow_skeleton_2": 15, "barrow_skeleton_1": 16, "barrow_skeleton_3": 11 }
DUEL game new reader old seed 10: dead 76 s king 25% hero 0% phase 2 kit 5 king's { "dodged": 6, "hit": 1 } hurt by { "king:": 17.5, "barrow_skeleton_2": 93.6, "barrow_skeleton_3": 59.9, "barrow_skeleton_1": 79.0 } n { "king:": 1, "barrow_skeleton_2": 17, "barrow_skeleton_3": 9, "barrow_skeleton_1": 14 }
TABLE game new reader old won 0 of 10
DUEL game new reader new seed 7: dead 132 s king 28% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_2": 74.2, "barrow_skeleton_1": 75.1, "barrow_skeleton_3": 101.0 } n { "barrow_skeleton_2": 16, "barrow_skeleton_1": 17, "barrow_skeleton_3": 24 }
DUEL game new reader new seed 1: dead 143 s king 30% hero 0% phase 2 kit 5 king's { "dodged": 8, "parried": 1 } hurt by { "barrow_skeleton_2": 88.1, "barrow_skeleton_3": 96.1, "barrow_skeleton_1": 66.3 } n { "barrow_skeleton_2": 23, "barrow_skeleton_3": 18, "barrow_skeleton_1": 15 }
DUEL game new reader new seed 2: dead 92 s king 30% hero 0% phase 2 kit 5 king's { "dodged": 6, "hit": 1 } hurt by { "king:": 14.7, "barrow_skeleton_2": 53.5, "barrow_skeleton_3": 94.4, "barrow_skeleton_1": 88.0 } n { "king:": 1, "barrow_skeleton_2": 9, "barrow_skeleton_3": 18, "barrow_skeleton_1": 14 }
DUEL game new reader new seed 3: dead 105 s king 12% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_2": 59.4, "barrow_skeleton_1": 83.0, "barrow_skeleton_3": 107.9 } n { "barrow_skeleton_2": 12, "barrow_skeleton_1": 15, "barrow_skeleton_3": 21 }
DUEL game new reader new seed 4: dead 82 s king 19% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_2": 91.4, "barrow_skeleton_1": 84.8, "barrow_skeleton_3": 73.9 } n { "barrow_skeleton_2": 20, "barrow_skeleton_1": 13, "barrow_skeleton_3": 10 }
DUEL game new reader new seed 5: dead 109 s king 4% hero 0% phase 2 kit 5 king's { "dodged": 6, "hit": 1 } hurt by { "barrow_skeleton_1": 86.6, "barrow_skeleton_3": 77.7, "barrow_skeleton_2": 65.9, "king:": 19.8 } n { "barrow_skeleton_1": 16, "barrow_skeleton_3": 10, "barrow_skeleton_2": 12, "king:": 1 }
DUEL game new reader new seed 6: dead 187 s king 29% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_2": 66.8, "barrow_skeleton_1": 103.3, "barrow_skeleton_3": 80.1 } n { "barrow_skeleton_2": 12, "barrow_skeleton_1": 21, "barrow_skeleton_3": 17 }
DUEL game new reader new seed 8: dead 116 s king 18% hero 0% phase 2 kit 5 king's { "dodged": 8 } hurt by { "barrow_skeleton_2": 75.0, "barrow_skeleton_1": 102.3, "barrow_skeleton_3": 72.9 } n { "barrow_skeleton_2": 17, "barrow_skeleton_1": 15, "barrow_skeleton_3": 13 }
DUEL game new reader new seed 9: dead 104 s king 21% hero 0% phase 2 kit 5 king's { "dodged": 8 } hurt by { "barrow_skeleton_2": 86.5, "barrow_skeleton_1": 75.8, "barrow_skeleton_3": 88.0 } n { "barrow_skeleton_2": 19, "barrow_skeleton_1": 13, "barrow_skeleton_3": 14 }
DUEL game new reader new seed 10: dead 134 s king 19% hero 0% phase 2 kit 5 king's { "dodged": 6, "hit": 1 } hurt by { "king:": 17.5, "barrow_skeleton_2": 88.7, "barrow_skeleton_1": 80.4, "barrow_skeleton_3": 63.4 } n { "king:": 1, "barrow_skeleton_2": 16, "barrow_skeleton_1": 17, "barrow_skeleton_3": 11 }
TABLE game new reader new won 0 of 10
DUEL game apart reader new seed 7: dead 132 s king 28% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_2": 74.2, "barrow_skeleton_1": 75.1, "barrow_skeleton_3": 101.0 } n { "barrow_skeleton_2": 16, "barrow_skeleton_1": 17, "barrow_skeleton_3": 24 }
DUEL game apart reader new seed 1: dead 135 s king 24% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_2": 81.8, "barrow_skeleton_3": 94.7, "barrow_skeleton_1": 73.6 } n { "barrow_skeleton_2": 17, "barrow_skeleton_3": 24, "barrow_skeleton_1": 11 }
DUEL game apart reader new seed 2: dead 177 s king 30% hero 0% phase 2 kit 5 king's { "dodged": 6, "hit": 1 } hurt by { "king:": 14.7, "barrow_skeleton_2": 79.7, "barrow_skeleton_3": 84.1, "barrow_skeleton_1": 72.0 } n { "king:": 1, "barrow_skeleton_2": 19, "barrow_skeleton_3": 21, "barrow_skeleton_1": 9 }
DUEL game apart reader new seed 3: dead 105 s king 12% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_2": 59.4, "barrow_skeleton_1": 83.0, "barrow_skeleton_3": 107.9 } n { "barrow_skeleton_2": 12, "barrow_skeleton_1": 15, "barrow_skeleton_3": 21 }
DUEL game apart reader new seed 4: dead 82 s king 19% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_2": 91.4, "barrow_skeleton_1": 84.8, "barrow_skeleton_3": 73.9 } n { "barrow_skeleton_2": 20, "barrow_skeleton_1": 13, "barrow_skeleton_3": 10 }
DUEL game apart reader new seed 5: dead 109 s king 4% hero 0% phase 2 kit 5 king's { "dodged": 6, "hit": 1 } hurt by { "barrow_skeleton_1": 86.6, "barrow_skeleton_3": 77.7, "barrow_skeleton_2": 65.9, "king:": 19.8 } n { "barrow_skeleton_1": 16, "barrow_skeleton_3": 10, "barrow_skeleton_2": 12, "king:": 1 }
DUEL game apart reader new seed 6: dead 187 s king 29% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_2": 66.8, "barrow_skeleton_1": 103.3, "barrow_skeleton_3": 80.1 } n { "barrow_skeleton_2": 12, "barrow_skeleton_1": 21, "barrow_skeleton_3": 17 }
DUEL game apart reader new seed 8: dead 112 s king 18% hero 0% phase 2 kit 5 king's { "dodged": 7, "downed": 1 } hurt by { "barrow_skeleton_2": 73.5, "barrow_skeleton_1": 92.4, "barrow_skeleton_3": 72.9, "king:": 11.4 } n { "barrow_skeleton_2": 16, "barrow_skeleton_1": 13, "barrow_skeleton_3": 13, "king:": 1 }
DUEL game apart reader new seed 9: dead 110 s king 21% hero 0% phase 2 kit 5 king's { "dodged": 8 } hurt by { "barrow_skeleton_2": 86.5, "barrow_skeleton_1": 70.1, "barrow_skeleton_3": 93.7 } n { "barrow_skeleton_2": 19, "barrow_skeleton_1": 12, "barrow_skeleton_3": 14 }
DUEL game apart reader new seed 10: dead 134 s king 19% hero 0% phase 2 kit 5 king's { "dodged": 6, "hit": 1 } hurt by { "king:": 17.5, "barrow_skeleton_2": 88.7, "barrow_skeleton_1": 80.4, "barrow_skeleton_3": 63.4 } n { "king:": 1, "barrow_skeleton_2": 16, "barrow_skeleton_1": 17, "barrow_skeleton_3": 11 }
TABLE game apart reader new won 0 of 10
DUEL game plain reader new seed 7: dead 104 s king 18% hero 0% phase 2 kit 5 king's { "dodged": 8 } hurt by { "barrow_skeleton_2": 114.5, "barrow_skeleton_3": 67.2, "barrow_skeleton_1": 68.4 } n { "barrow_skeleton_2": 14, "barrow_skeleton_3": 8, "barrow_skeleton_1": 8 }
DUEL game plain reader new seed 1: dead 102 s king 9% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_3": 80.0, "barrow_skeleton_1": 76.5, "barrow_skeleton_2": 93.5 } n { "barrow_skeleton_3": 10, "barrow_skeleton_1": 10, "barrow_skeleton_2": 11 }
DUEL game plain reader new seed 2: WON 133 s king 0% hero 20% phase 2 kit 5 king's { "dodged": 5, "hit": 1 } hurt by { "king:": 14.7, "barrow_skeleton_3": 78.8, "barrow_skeleton_2": 83.3, "barrow_skeleton_1": 53.1 } n { "king:": 1, "barrow_skeleton_3": 10, "barrow_skeleton_2": 11, "barrow_skeleton_1": 7 }
DUEL game plain reader new seed 3: WON 87 s king 0% hero 38% phase 2 kit 5 king's { "dodged": 8 } hurt by { "barrow_skeleton_2": 76.8, "barrow_skeleton_3": 62.5, "barrow_skeleton_1": 72.5 } n { "barrow_skeleton_2": 11, "barrow_skeleton_3": 8, "barrow_skeleton_1": 9 }
DUEL game plain reader new seed 4: dead 72 s king 6% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_2": 97.0, "barrow_skeleton_3": 70.5, "barrow_skeleton_1": 82.5 } n { "barrow_skeleton_2": 11, "barrow_skeleton_3": 10, "barrow_skeleton_1": 9 }
DUEL game plain reader new seed 5: dead 67 s king 7% hero 0% phase 2 kit 5 king's { "dodged": 6 } hurt by { "barrow_skeleton_3": 90.3, "barrow_skeleton_1": 68.7, "barrow_skeleton_2": 91.0 } n { "barrow_skeleton_3": 12, "barrow_skeleton_1": 8, "barrow_skeleton_2": 12 }
DUEL game plain reader new seed 6: WON 69 s king 0% hero 57% phase 2 kit 4 king's { "dodged": 8 } hurt by { "barrow_skeleton_2": 66.9, "barrow_skeleton_3": 66.1, "barrow_skeleton_1": 40.0 } n { "barrow_skeleton_2": 9, "barrow_skeleton_3": 9, "barrow_skeleton_1": 5 }
DUEL game plain reader new seed 8: WON 97 s king 0% hero 53% phase 2 kit 5 king's { "dodged": 8 } hurt by { "barrow_skeleton_2": 67.5, "barrow_skeleton_3": 57.3, "barrow_skeleton_1": 71.5 } n { "barrow_skeleton_2": 10, "barrow_skeleton_3": 8, "barrow_skeleton_1": 9 }
DUEL game plain reader new seed 9: dead 58 s king 2% hero 0% phase 2 kit 5 king's { "dodged": 7 } hurt by { "barrow_skeleton_2": 99.1, "barrow_skeleton_1": 79.8, "barrow_skeleton_3": 71.4 } n { "barrow_skeleton_2": 14, "barrow_skeleton_1": 10, "barrow_skeleton_3": 9 }
DUEL game plain reader new seed 10: WON 62 s king 0% hero 22% phase 2 kit 5 king's { "dodged": 6, "hit": 1 } hurt by { "king:": 17.5, "barrow_skeleton_2": 72.2, "barrow_skeleton_1": 39.6, "barrow_skeleton_3": 97.9 } n { "king:": 1, "barrow_skeleton_2": 9, "barrow_skeleton_1": 5, "barrow_skeleton_3": 13 }
TABLE game plain reader new won 5 of 10
```

6 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| duel2_games_apart_readers_new | PASS | 105 | 3.7 | 2 |
| duel2_games_new_readers_new | PASS | 96 | 3.7 | 2 |
| duel2_games_new_readers_old | PASS | 91 | 3.7 | 2 |
| duel2_games_old_readers_new | PASS | 110 | 3.7 | 2 |
| duel2_games_old_readers_old | PASS | 111 | 3.7 | 2 |
| duel2_games_plain_readers_new | PASS | 89 | 3.7 | 2 |
