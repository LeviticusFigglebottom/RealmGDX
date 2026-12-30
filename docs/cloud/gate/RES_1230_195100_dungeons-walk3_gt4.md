# Result 1230_195100_dungeons-walk3_gt4 (final)
- branch: claude/prod-dungeons-r29-z; run on 373f2e84; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

**The walk WITH the fight: boss_slain true, way_out true, ended "cleared".** On 373f2e84e9, seed 1 as the tool types it, 0 ERROR line. (Run with --fixed-fps 60, as the tool's own head says.)

- From Marta's word ("a good walk south-east along the road to Ithenholt") by the road, 1555 m on keys, in by the mouth, through 13/15 rooms and 3 of 3 riddles, Hrodgar Under-Lord slain, out by the mouth (true), 5.2 minutes below.
- 0 falls, 1 draught drunk, health 36 to 39 from the king's fight on. 10 fights, 291 swings.
- One thing for the eye: "no_words" 1, "(none) reward": at the reward he found no words on the HUD.

**The walk with --whole: boss_slain true, way_out true, ended "cleared" too:** 13/15 rooms, 3 of 3 riddles, out by the mouth true, 5.1 minutes below, 0 falls, "no_words" 1, 0 ERROR line. Both walks are final. c0846200dd differs from this sha in a test's name only (1230_200351), so they stand for it as well.

The walk with the fight, all PLAY_ lines:
```
PLAY_MOUTHS after 0 s: ["site_1 ", "site_2 ", "site_3 ", "site_4 ", "site_5 ", "site_6 ", "site_7 ", "site_8 ", "site_9 ", "site_10 ", "site_11 made_bearers_fire_1", "site_12 "]
PLAY_TOLD ["there is light in the Lamplit Howe at night, going down and down | a good walk south-east along the road to Ithenholt | made:site_11"]
PLAY_ROAD { &"points": 410, &"metres": 1555, &"how": { "keys+step": 1, "keys": 136 }, &"left_m": 7, &"minutes": 217 }
PLAY_AT 0.2 min (636 s of real time, frame 19 ms, physics 48 ms) level 0, L0R01, health 100, swings 2, falls 0
PLAY_AT 0.3 min (647 s of real time, frame 11 ms, physics 6 ms) level 0, L0R01, health 98, swings 17, falls 0
PLAY_RIDDLE pz0 bearers_fires solved true
PLAY_AT 0.5 min (674 s of real time, frame 3195 ms, physics 5 ms) level 0, L0R03, health 98, swings 17, falls 0
PLAY_SWING 25 at Skeleton 1.14 m (-0.26 up), health 30 of 64, state recover, he: busy true, wind 35, in water false; landed { "Skeleton": [6, 105.4] }
PLAY_AT 0.7 min (682 s of real time, frame 13 ms, physics 20 ms) level 0, , health 87, swings 30, falls 0
PLAY_SWING 50 at Skeleton 1.68 m (-0.01 up), health 27 of 64, state recover, he: busy true, wind 30, in water false; landed { "Skeleton": [10, 179.4] }
PLAY_AT 0.8 min (692 s of real time, frame 13 ms, physics 8 ms) level 0, , health 77, swings 51, falls 0
PLAY_AT 1.0 min (698 s of real time, frame 13 ms, physics 21 ms) level 0, L0R04, health 75, swings 74, falls 0
PLAY_SWING 75 at Skeleton 1.13 m (-0.01 up), health 32 of 64, state recover, he: busy true, wind 36, in water false; landed { "Skeleton": [12, 217.2], "Mummy": [5, 76.0] }
PLAY_AT 1.2 min (714 s of real time, frame 12 ms, physics 20 ms) level 0, L0R04, health 74, swings 87, falls 0
PLAY_AT 1.3 min (727 s of real time, frame 13 ms, physics 5 ms) level 0, , health 74, swings 91, falls 0
PLAY_AT 1.5 min (754 s of real time, frame 9 ms, physics 10 ms) level 0, L0R05, health 74, swings 91, falls 0
PLAY_RIDDLE pz1 bearers_fires solved true
PLAY_AT 1.7 min (766 s of real time, frame 14 ms, physics 3 ms) level 0, , health 74, swings 91, falls 0
PLAY_AT 1.8 min (777 s of real time, frame 10 ms, physics 3 ms) level 0, L0R02, health 74, swings 91, falls 0
PLAY_AT 2.0 min (785 s of real time, frame 6 ms, physics 4 ms) level 0, L0R07, health 74, swings 91, falls 0
PLAY_AT 2.2 min (796 s of real time, frame 8 ms, physics 3 ms) level 0, , health 74, swings 91, falls 0
PLAY_AT 2.3 min (807 s of real time, frame 17 ms, physics 7 ms) level 1, L1R01, health 74, swings 91, falls 0
PLAY_SWING 100 at Skeleton 1.48 m (0.24 up), health 10 of 64, state recover, he: busy true, wind 41, in water false; landed { "Skeleton": [21, 384.3], "Mummy": [5, 76.0] }
PLAY_AT 2.5 min (818 s of real time, frame 11 ms, physics 15 ms) level 1, L1R01, health 72, swings 104, falls 0
PLAY_AT 2.7 min (827 s of real time, frame 8 ms, physics 18 ms) level 1, L1R02, health 72, swings 109, falls 0
PLAY_AT 2.8 min (846 s of real time, frame 12 ms, physics 4 ms) level 1, L1R02, health 54, swings 119, falls 0
PLAY_AT 3.0 min (865 s of real time, frame 2871 ms, physics 8 ms) level 1, L1R02, health 53, swings 124, falls 0
PLAY_RIDDLE pz2 bearers_fires solved true
PLAY_AT 3.2 min (881 s of real time, frame 9 ms, physics 3 ms) level 1, L1R03, health 53, swings 124, falls 0
PLAY_AT 3.3 min (898 s of real time, frame 18 ms, physics 3 ms) level 1, L1R03, health 53, swings 124, falls 0
PLAY_AT 3.5 min (903 s of real time, frame 9 ms, physics 8 ms) level 1, L1R02, health 53, swings 124, falls 0
PLAY_SWING 125 at Skeleton 1.50 m (-0.01 up), health 64 of 64, state recover, he: busy true, wind 77, in water false; landed { "Skeleton": [24, 438.8], "Mummy": [5, 76.0], "Restless Ghost": [7, 92.3] }
PLAY_AT 3.8 min (918 s of real time, frame 13 ms, physics 19 ms) level 1, L1R01, health 38, swings 143, falls 0
PLAY_SWING 150 at Hrodgar Under-Lord 1.75 m (0.24 up), health 356 of 410, state recover, he: busy true, wind 6, in water false; landed { "Skeleton": [32, 582.0], "Mummy": [5, 76.0], "Restless Ghost": [7, 92.3], "Hrodgar Under-Lord": [3, 83.0] }
PLAY_AT 4.0 min (924 s of real time, frame 10 ms, physics 16 ms) level 1, L1R01, health 37, swings 166, falls 0
PLAY_SWING 175 at Hrodgar Under-Lord 1.73 m (0.25 up), health 234 of 410, state recover, he: busy true, wind 0, in water false; landed { "Skeleton": [32, 582.0], "Mummy": [5, 76.0], "Restless Ghost": [7, 92.3], "Hrodgar Under-Lord": [9, 176.4] }
PLAY_AT 4.2 min (936 s of real time, frame 13 ms, physics 11 ms) level 1, L1R01, health 36, swings 182, falls 0
PLAY_SWING 200 at Hrodgar Under-Lord 1.12 m (-0.01 up), health 110 of 410, state recover, he: busy true, wind 34, in water false; landed { "Skeleton": [34, 619.0], "Mummy": [5, 76.0], "Restless Ghost": [7, 92.3], "Hrodgar Under-Lord": [15, 299.9] }
PLAY_AT 4.3 min (960 s of real time, frame 3112 ms, physics 2 ms) level 1, L1R01, health 36, swings 211, falls 0
PLAY_SWING 225 at Hrodgar Under-Lord 1.05 m (-0.01 up), health 78 of 410, state recover, he: busy true, wind 23, in water false; landed { "Skeleton": [35, 654.6], "Mummy": [5, 76.0], "Restless Ghost": [7, 92.3], "Hrodgar Under-Lord": [23, 332.5] }
PLAY_AT 4.5 min (1002 s of real time, frame 244 ms, physics 11 ms) level 1, L1R01, health 39, swings 226, falls 0
PLAY_SWING 250 at Hrodgar Under-Lord 1.62 m (-0.01 up), health 46 of 410, state recover, he: busy true, wind 0, in water false; landed { "Skeleton": [35, 654.6], "Mummy": [5, 76.0], "Restless Ghost": [7, 92.3], "Hrodgar Under-Lord": [29, 363.7] }
PLAY_SWING 275 at Hrodgar Under-Lord 1.16 m (-0.01 up), health 20 of 410, state recover, he: busy false, wind 4, in water false; landed { "Skeleton": [35, 654.6], "Mummy": [5, 76.0], "Restless Ghost": [7, 92.3], "Hrodgar Under-Lord": [34, 389.9] }
PLAY_AT 4.8 min (1059 s of real time, frame 177 ms, physics 2 ms) level 1, L1R01, health 37, swings 282, falls 0
PLAY_AT 5.0 min (1082 s of real time, frame 12 ms, physics 9 ms) level 1, , health 37, swings 291, falls 0
PLAY_AT 5.2 min (1090 s of real time, frame 10 ms, physics 7 ms) level 0, L0R00, health 37, swings 291, falls 0
PLAY_ROW {"boss_slain":true,"drinks":1,"ended":"cleared","error_lines":[],"errors":0,"falls":0,"fights":10,"found":["You take A silver locket with a lock of hair, 7 coppers. Matron Edyth Barrow in Belorgard would want this back.","You take the oath-ring of Hrodgar Under-Lord. A twisted gold ring with a dark stone, too wide for any living hand. Men swore on it, and he held them to it after"],"guards":68,"hits":{"Hrodgar Under-Lord":[38,410.5],"Mummy":[5,76.0],"Restless Ghost":[7,92.3],"Skeleton":[35,654.6]},"jumped_over":4,"jumps":4,"killed_by":[],"kind":"crypt","levels":2,"lost_s":0.0,"minutes":5.2,"moment":"","mouth_out_prompt":"[@interact] Climb back up","mouth_prompt":"[@interact] Go down into The Lamplit Howe / Old bones scattered at the threshold, a breath of the grave from the dark: a barrow; a hold, two levels down: under the half hour; a fair match for you","no_words":1,"out_by_mouth":true,"out_of_reach":1,"out_s":17,"prompts":{"(none) reward":1,"[@interact] Go down to the king's floor":1,"[@interact] Look at the bearers":3,"[@interact] Look closer":2,"[@interact] Open it":1,"[@interact] Take it":3},"puzzles_seen":3,"puzzles_solved":3,"road":{"how":{"keys":136,"keys+step":1},"left_m":7,"metres":1555,"minutes":217,"points":410},"rooms":"13/15","secrets":0,"secrets_opened":0,"size":"hold","step_fallbacks":0,"struck":{"blocked":[41,18.1],"guard_break":[19,0.0],"hit":[6,66.0],"missed":[1,0.0],"parried":[3,0.0]},"style":"guard","swings":291,"tier":1,"to_marta":"keys+step(stuck 2m short)","to_mouth":"keys","toasts":50,"told":["there is light in the Lamplit Howe at night, going down and down | a good walk south-east along the road to Ithenholt | made:site_11"],"trophy":"[@interact] Take the oath-ring of Hrodgar Under-Lord","way_out":true,"way_out_prompt":"[@interact] Climb out by the bearers' ropes"}
```

The walk with --whole, all PLAY_ lines:
```
PLAY_MOUTHS after 0 s: ["site_1 ", "site_2 ", "site_3 ", "site_4 ", "site_5 ", "site_6 ", "site_7 ", "site_8 ", "site_9 ", "site_10 ", "site_11 made_bearers_fire_1", "site_12 "]
PLAY_TOLD ["there is light in the Lamplit Howe at night, going down and down | a good walk south-east along the road to Ithenholt | made:site_11"]
PLAY_ROAD { &"points": 411, &"metres": 1560, &"how": { "keys+step": 1, "keys": 136 }, &"left_m": 7, &"minutes": 219 }
PLAY_AT 0.2 min (648 s of real time, frame 15 ms, physics 23 ms) level 0, L0R01, health 100, swings 2, falls 0
PLAY_AT 0.3 min (658 s of real time, frame 11 ms, physics 4 ms) level 0, L0R01, health 100, swings 17, falls 0
PLAY_RIDDLE pz0 bearers_fires solved true
PLAY_AT 0.5 min (682 s of real time, frame 3532 ms, physics 4 ms) level 0, L0R03, health 100, swings 17, falls 0
PLAY_SWING 25 at Skeleton 1.86 m (-1.01 up), health 64 of 64, state recover, he: busy true, wind 40, in water false; landed { "Skeleton": [6, 105.4] }
PLAY_AT 0.7 min (689 s of real time, frame 14 ms, physics 19 ms) level 0, , health 100, swings 30, falls 0
PLAY_AT 0.8 min (704 s of real time, frame 14 ms, physics 26 ms) level 0, , health 100, swings 41, falls 0
PLAY_SWING 50 at Skeleton 1.73 m (0.55 up), health 32 of 64, state recover, he: busy true, wind 20, in water false; landed { "Skeleton": [9, 159.9] }
PLAY_AT 1.0 min (715 s of real time, frame 10 ms, physics 21 ms) level 0, , health 100, swings 54, falls 0
PLAY_AT 1.2 min (731 s of real time, frame 12 ms, physics 18 ms) level 0, L0R04, health 100, swings 63, falls 0
PLAY_AT 1.3 min (745 s of real time, frame 11 ms, physics 6 ms) level 0, , health 100, swings 72, falls 0
PLAY_AT 1.5 min (763 s of real time, frame 10 ms, physics 10 ms) level 0, L0R05, health 100, swings 72, falls 0
PLAY_SWING 75 at Skeleton 1.77 m (-0.01 up), health 32 of 64, state recover, he: busy true, wind 94, in water false; landed { "Skeleton": [16, 289.2], "Mummy": [5, 76.0] }
PLAY_RIDDLE pz1 bearers_fires solved true
PLAY_AT 1.7 min (781 s of real time, frame 11 ms, physics 3 ms) level 0, , health 100, swings 80, falls 0
PLAY_AT 1.8 min (788 s of real time, frame 10 ms, physics 2 ms) level 0, L0R02, health 100, swings 80, falls 0
PLAY_AT 2.0 min (799 s of real time, frame 19 ms, physics 15 ms) level 0, , health 100, swings 80, falls 0
PLAY_AT 2.2 min (811 s of real time, frame 9 ms, physics 11 ms) level 0, L0R07, health 100, swings 80, falls 0
PLAY_AT 2.3 min (819 s of real time, frame 10 ms, physics 5 ms) level 0, L0R02, health 100, swings 80, falls 0
PLAY_AT 2.5 min (834 s of real time, frame 21 ms, physics 5 ms) level 1, L1R01, health 100, swings 80, falls 0
PLAY_AT 2.7 min (843 s of real time, frame 9 ms, physics 4 ms) level 1, L1R02, health 100, swings 93, falls 0
PLAY_SWING 100 at Restless Ghost 1.35 m (0.00 up), health 51 of 90, state recover, he: busy false, wind 66, in water false; landed { "Skeleton": [22, 399.0], "Mummy": [5, 76.0], "Restless Ghost": [3, 38.9] }
PLAY_AT 2.8 min (853 s of real time, frame 14 ms, physics 33 ms) level 1, L1R02, health 100, swings 106, falls 0
PLAY_AT 3.0 min (875 s of real time, frame 2767 ms, physics 3 ms) level 1, , health 100, swings 108, falls 0
PLAY_RIDDLE pz2 bearers_fires solved true
PLAY_AT 3.2 min (892 s of real time, frame 11 ms, physics 3 ms) level 1, L1R02, health 100, swings 112, falls 0
PLAY_AT 3.3 min (906 s of real time, frame 12 ms, physics 5 ms) level 1, L1R03, health 100, swings 112, falls 0
PLAY_AT 3.5 min (921 s of real time, frame 10 ms, physics 3 ms) level 1, L1R03, health 100, swings 112, falls 0
PLAY_AT 3.7 min (926 s of real time, frame 10 ms, physics 5 ms) level 1, , health 100, swings 112, falls 0
PLAY_AT 3.8 min (935 s of real time, frame 12 ms, physics 7 ms) level 1, , health 100, swings 120, falls 0
PLAY_SWING 125 at Hrodgar Under-Lord 1.49 m (-0.01 up), health 361 of 410, state recover, he: busy true, wind 76, in water false; landed { "Skeleton": [28, 508.0], "Mummy": [5, 76.0], "Restless Ghost": [7, 92.3], "Hrodgar Under-Lord": [2, 48.8] }
PLAY_AT 4.0 min (941 s of real time, frame 9 ms, physics 16 ms) level 1, L1R01, health 100, swings 138, falls 0
PLAY_SWING 150 at Hrodgar Under-Lord 1.57 m (0.24 up), health 249 of 410, state recover, he: busy false, wind 2, in water false; landed { "Skeleton": [32, 582.8], "Mummy": [5, 76.0], "Restless Ghost": [7, 92.3], "Hrodgar Under-Lord": [8, 161.2] }
PLAY_AT 4.2 min (951 s of real time, frame 339 ms, physics 30 ms) level 1, L1R01, health 100, swings 165, falls 0
PLAY_SWING 175 at Skeleton 1.87 m (-0.01 up), health 32 of 64, state recover, he: busy true, wind 15, in water false; landed { "Skeleton": [32, 582.8], "Mummy": [5, 76.0], "Restless Ghost": [7, 92.3], "Hrodgar Under-Lord": [14, 289.0] }
PLAY_AT 4.3 min (1003 s of real time, frame 177 ms, physics 3 ms) level 1, L1R01, health 100, swings 181, falls 0
PLAY_SWING 200 at Hrodgar Under-Lord 1.29 m (-0.01 up), health 84 of 410, state recover, he: busy true, wind 2, in water false; landed { "Skeleton": [34, 617.0], "Mummy": [5, 76.0], "Restless Ghost": [7, 92.3], "Hrodgar Under-Lord": [21, 326.0] }
PLAY_AT 4.5 min (1027 s of real time, frame 186 ms, physics 3 ms) level 1, L1R01, health 100, swings 211, falls 0
PLAY_SWING 225 at Hrodgar Under-Lord 1.63 m (-0.01 up), health 58 of 410, state recover, he: busy true, wind 32, in water false; landed { "Skeleton": [36, 651.2], "Mummy": [5, 76.0], "Restless Ghost": [7, 92.3], "Hrodgar Under-Lord": [26, 352.2] }
PLAY_AT 4.7 min (1055 s of real time, frame 183 ms, physics 17 ms) level 1, L1R01, health 100, swings 238, falls 0
PLAY_SWING 250 at Hrodgar Under-Lord 1.88 m (-0.01 up), health 22 of 410, state recover, he: busy true, wind 0, in water false; landed { "Skeleton": [36, 651.2], "Mummy": [5, 76.0], "Restless Ghost": [7, 92.3], "Hrodgar Under-Lord": [33, 388.4] }
PLAY_AT 4.8 min (1084 s of real time, frame 179 ms, physics 3 ms) level 1, L1R01, health 100, swings 265, falls 0
PLAY_AT 5.0 min (1099 s of real time, frame 12 ms, physics 6 ms) level 1, L1R03, health 100, swings 266, falls 0
PLAY_ROW {"boss_slain":true,"drinks":0,"ended":"cleared","error_lines":[],"errors":0,"falls":0,"fights":9,"found":["You take A silver locket with a lock of hair, 7 coppers. Matron Edyth Barrow in Belorgard would want this back.","You take the oath-ring of Hrodgar Under-Lord. A twisted gold ring with a dark stone, too wide for any living hand. Men swore on it, and he held them to it after"],"guards":68,"hits":{"Hrodgar Under-Lord":[38,414.6],"Mummy":[5,76.0],"Restless Ghost":[7,92.3],"Skeleton":[36,651.2]},"jumped_over":3,"jumps":3,"killed_by":[],"kind":"crypt","levels":2,"lost_s":0.0,"minutes":5.1,"moment":"","mouth_out_prompt":"[@interact] Climb back up","mouth_prompt":"[@interact] Go down into The Lamplit Howe / Old bones scattered at the threshold, a breath of the grave from the dark: a barrow; a hold, two levels down: under the half hour; a fair match for you","no_words":1,"out_by_mouth":true,"out_of_reach":1,"out_s":18,"prompts":{"(none) reward":1,"[@interact] Go down to the king's floor":1,"[@interact] Look at the bearers":3,"[@interact] Look closer":2,"[@interact] Open it":1,"[@interact] Take it":3},"puzzles_seen":3,"puzzles_solved":3,"road":{"how":{"keys":136,"keys+step":1},"left_m":7,"metres":1560,"minutes":219,"points":411},"rooms":"13/15","secrets":0,"secrets_opened":0,"size":"hold","step_fallbacks":0,"struck":{"blocked":[53,23.3],"guard_break":[12,0.0],"hit":[7,68.2]},"style":"guard","swings":266,"tier":1,"to_marta":"keys+step(stuck 2m short)","to_mouth":"keys","toasts":48,"told":["there is light in the Lamplit Howe at night, going down and down | a good walk south-east along the road to Ithenholt | made:site_11"],"trophy":"[@interact] Take the oath-ring of Hrodgar Under-Lord","way_out":true,"way_out_prompt":"[@interact] Climb out by the bearers' ropes"}
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| walk with the fight | --fixed-fps 60 --place=bearers_fire | PASS | 1102 | 6.1 | 0 | 3 | 373f2e84 |
| walk whole | --fixed-fps 60 --place=bearers_fire --whole | PASS | 1120 | 6.0 | 0 | 3 | 373f2e84 |
