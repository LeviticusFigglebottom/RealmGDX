# Result 1223_025743_weapons-breath3 (final)
- branch: claude/fix-defeat-breath @ 2b05e7f9 (with) and a62d002e (without); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 7 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

- **free_without_2 shows a second way to stand for ever, and it has nothing to do with the bier: a goblin locks him.** From second 128 to 943 he stood with his back to the wall at (8195.5, 2.5, -19.0), 11 health, the goblin (43 health) 1.5 m before him. The goblin winds up, he guards, the blow is caught but staggers him (STAGGER in half the lines, BLOCK in the rest), and when he is free again the goblin winds up anew. For more than 13 minutes no health was lost on either side and he had no moment for a blow or a spell. staff1 of 1223_014358 stood 1.2 m from there with a goblin too.
- free_with_2 was stopped by GT4 when the stand-off over the bier had lasted two full fights (150 s); the others ran their 900 s.
- **free_with_1 and free_without_1: 0 downs each (as the other two free runs). In free_with_1 the six others were dead 74 s after he came in; the rest of its time is the old stand-off with the seventh skeleton over the bier** (4.0 m, it at (8179.6, 1.5, 14.4) in "stalk", 24 health left). 2b05e7f9 and a62d002e do not have the ground behind the stone (143437a9), so a `free` run cannot end by itself unless that skeleton happens to come.
- **The staff who stands still does no better with the breath, rather worse (two runs each way, so numbers, not proof):**

| | downs in the first 300 s | first foe falls (s of the process; he comes in at about 100) | six foes down |
|---|---|---|---|
| with, 1 and 2 | 17, 16 | 296, 324 | 690, 641 |
| without, 1 and 2 | 12, 12 | 161, 147 | 361, 331 |

  With the breath he falls every 13 to 15 s, one fall like the other: six seconds of breath, then down again. Without it the falls come in bunches with a minute of fighting between, and the first spider dies in half the time. What his six seconds are worth stands in `after` of the CAREFUL lines where a run ended by itself; in still_without_1 most entries are "0 rolls, 26 to 29 after 1.5 to 3.5 s": his four rolls are gone after three falls.

`still` = still=1, `free` = he gives ground; `with` = 2b05e7f9, `without` = a62d002e; the driver of f1654607 in both; times from his coming in

| run | downs | by whom | alive at the end | seconds below | downs in the first 300 s |
|---|---|---|---|---|---|
| free_with_1 | 0, stopped | - | not told | 852+ | 0 |
| free_with_2 | 0, stopped | - | not told | 240+ | 0 |
| free_without_1 | 0, stopped | - | not told | 836+ | 0 |
| free_without_2 | 0, stopped | - | not told | 866+ | 0 |
| still_with_1 | 34, stopped | - | not told | 851+ | 17 |
| still_with_2 | 31, stopped | - | not told | 867+ | 16 |
| still_without_1 | 21 | Giant Spider 3, Goblin 5, Skeleton 13 | 0 of 7 | 443 | 12 |
| still_without_2 | 15, stopped | - | not told | 874+ | 12 |

The CAREFUL lines whole:
```
still_without_1: CAREFUL {"after":["up 40, 1 rolls, 58 after 1.0 s","up 40, 1 rolls, 58 after 1.1 s","up 40, 1 rolls, 58 after 1.0 s","up 40, 0 rolls, 29 after 1.6 s","up 40, 0 rolls, 28 after 1.7 s","up 40, 0 rolls, 28 after 1.5 s","up 40, 0 rolls, 28 after 1.7 s","up 40, 0 rolls, 29 after 1.7 s","up 40, 0 rolls, 27 after 1.7 s","up 40, 0 rolls, 26 after 3.5 s","up 40, 0 rolls, 26 after 2.6 s","up 40, 0 rolls, 27 after 2.5 s","up 40, 0 rolls, 26 after 1.8 s","up 40, 0 rolls, 26 after 1.8 s","up 40, 0 rolls, 26 after 1.8 s","up 40, 0 rolls, 26 after 1.8 s","up 40, 0 rolls, 27 after 1.8 s","up 40, 0 rolls, 26 after 1.8 s","up 40, 0 rolls, 27 after 1.7 s","up 40, 0 rolls, 27 after 1.7 s","up 40, 0 rolls, 26 after 1.8 s"],"alive":0,"alive_after_round":1,"arm":"staff","bandages":4,"blows_with_staff":12,"broken":0,"casts":60,"downs":21,"downs_by":{"Giant Spider":3,"Goblin":5,"Skeleton":13},"errors":0,"fights":[{"down":true,"hp0":86,"hp1":0,"secs":14.6},{"down":true,"hp0":58,"hp1":0,"secs":10.4},{"down":true,"hp0":58,"hp1":0,"secs":13.2},{"down":false,"hp0":58,"hp1":54,"secs":1.6},{"down":true,"hp0":78,"hp1":0,"secs":11.1},{"down":false,"hp0":29,"hp1":29,"secs":75.0},{"down":true,"hp0":29,"hp1":0,"secs":6.0},{"down":true,"hp0":28,"hp1":0,"secs":2.5},{"down":true,"hp0":28,"hp1":0,"secs":2.5},{"down":true,"hp0":28,"hp1":0,"secs":6.3},{"down":false,"hp0":29,"hp1":29,"secs":1.6},{"down":true,"hp0":29,"hp1":0,"secs":7.6},{"down":false,"hp0":27,"hp1":27,"secs":0.5},{"down":true,"hp0":27,"hp1":0,"secs":17.6},{"down":true,"hp0":26,"hp1":0,"secs":3.3},{"down":true,"hp0":26,"hp1":0,"secs":9.9},{"down":true,"hp0":27,"hp1":0,"secs":2.6},{"down":true,"hp0":26,"hp1":0,"secs":2.3},{"down":true,"hp0":26,"hp1":0,"secs":2.3},{"down":false,"hp0":26,"hp1":0,"secs":75.0},{"down":true,"hp0":0,"hp1":0,"secs":1.1},{"down":true,"hp0":26,"hp1":0,"secs":2.8},{"down":true,"hp0":27,"hp1":0,"secs":2.9},{"down":true,"hp0":26,"hp1":0,"secs":2.9},{"down":true,"hp0":27,"hp1":0,"secs":2.9},{"down":true,"hp0":27,"hp1":0,"secs":2.7},{"down":false,"hp0":26,"hp1":26,"secs":0.5}],"foes":7,"given_up":0,"hoard":{"awake_when_he_reaches_for_it":false,"hp0":27,"hp1":27,"leader_m":[6.8,6.8,6.8,6.8,6.8,6.8,6.8,6.8],"opened":true,"post_to_chest_m":5.8,"prompt":"[E] Open the chest","still_open":false,"woke_at_m":-1.0},"hurt_by":{"?":14.1,"Giant Spider":201.4,"Goblin":158.2,"Skeleton":216.5},"last_ones":["barrow_skeleton_1: fight, alive","barrow_skeleton_1: fight, dead"],"left":52,"longest_without_s":75.0,"secs":442.681,"still":true,"stood_back":0,"used":{"bandages":4,"food":1}}
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| free_with_1 | **TIMEOUT** | 963 | 0.0 |  |
| free_with_2 | killed for memory | 332 | 0.0 |  |
| free_without_1 | **TIMEOUT** | 963 | 0.0 |  |
| free_without_2 | **TIMEOUT** | 963 | 0.0 |  |
| still_with_1 | **TIMEOUT** | 963 | 0.0 |  |
| still_with_2 | **TIMEOUT** | 963 | 0.0 |  |
| still_without_1 | PASS | 550 | 2.5 |  |
| still_without_2 | **TIMEOUT** | 963 | 0.0 |  |

```
free_with_1
  [d2 05:40 +700m] (8181,11) DUNGEON:Hollowbone Barrow Hollowbone Barrow |  | (ten-minute mark) => doing:  | GOAL '(no goal line in this build)' | prompt '' | panel '' |  | slow 30 ms
  . hp 80 WINDUP back false on false guard false held true sees true | Skeleton stalk 24 4.0 m, at (8179.6, 1.5, 14.4), he at (8181.2, 1.5, 10.7)
  . hp 80 IDLE back false on false guard false held false sees true | Skeleton stalk 24 4.0 m, at (8179.6, 1.5, 14.4), he at (8181.2, 1.5, 10.7)
  . hp 80 WINDUP back false on false guard false held true sees true | Skeleton stalk 24 4.0 m, at (8179.6, 1.5, 14.4), he at (8181.2, 1.5, 10.7)
free_without_1
  . hp 80 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8181.2, 1.5, 10.6)
  [d2 05:30 +690m] (8181,11) DUNGEON:Hollowbone Barrow Hollowbone Barrow |  | (ten-minute mark) => doing:  | GOAL '(no goal line in this build)' | prompt '' | panel '' |  | slow 29 ms
  . hp 80 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8181.2, 1.5, 10.6)
  . hp 80 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8181.2, 1.5, 10.6)
free_without_2
  TOAST [d2 05:32 +692m] The goblin falls. You take: goblin brew, Bundle of Village Tools, Handful of Bright Trinkets, Handful of Bright Trinkets.
  TOAST [d2 05:32 +692m] Nothing on 5. Put something there from your pack.
  TOAST [d2 05:32 +692m] Nothing on 6. Put something there from your pack.
  . hp 80 IDLE back false on false guard false held true sees true | Goblin stalk 60 6.7 m, at (8195.3, 2.5, 5.0), he at (8192.4, 2.5, -0.9)
still_with_1
  [d2 05:40 +700m] (8181,12) DUNGEON:Hollowbone Barrow Hollowbone Barrow |  | (ten-minute mark) => doing:  | GOAL '(no goal line in this build)' | prompt '[E] Read the stone' | panel '' |  | slow 23 ms
  . hp 17 IDLE back false on false guard false held false sees true | Skeleton stalk 64 2.2 m, at (8179.6, 1.5, 14.4), he at (8180.7, 1.5, 12.4)
  . hp 17 BLOCK back false on false guard true held false sees true | Skeleton windup 64 2.2 m, at (8179.6, 1.5, 14.4), he at (8180.7, 1.5, 12.4)
  . hp 17 IDLE back false on false guard false held false sees true | Skeleton windup 64 2.2 m, at (8179.6, 1.5, 14.4), he at (8180.7, 1.5, 12.4)
still_with_2
  . hp 7 BLOCK back false on false guard true held false sees true | Skeleton windup 64 2.2 m, at (8179.6, 1.5, 14.4), he at (8180.8, 1.5, 12.5)
  . hp 7 IDLE back false on false guard false held false sees true | Skeleton stalk 64 2.2 m, at (8179.6, 1.5, 14.4), he at (8180.8, 1.5, 12.5)
  . hp 7 IDLE back false on false guard false held false sees true | Skeleton stalk 64 2.2 m, at (8179.6, 1.5, 14.4), he at (8180.8, 1.5, 12.5)
  . hp 7 BLOCK back false on false guard true held false sees true | Skeleton windup 64 2.2 m, at (8179.6, 1.5, 14.4), he at (8180.8, 1.5, 12.5)
still_without_2
  . hp 25 RECOVER back false on false guard false held true sees true | Skeleton stalk 44 3.6 m, at (8179.6, 1.5, 14.4), he at (8181.1, 1.5, 11.1)
  . hp 25 WINDUP back false on false guard false held false sees true | Skeleton stalk 44 3.6 m, at (8179.6, 1.5, 14.4), he at (8181.1, 1.5, 11.1)
  . hp 25 RECOVER back false on false guard false held true sees true | Skeleton stalk 44 3.6 m, at (8179.6, 1.5, 14.4), he at (8181.1, 1.5, 11.1)
  [d2 06:00 +720m] (8181,11) DUNGEON:Hollowbone Barrow Hollowbone Barrow |  | (ten-minute mark) => doing:  | GOAL '(no goal line in this build)' | prompt '' | panel '' |  | slow 30 ms
```
