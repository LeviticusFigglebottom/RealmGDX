# Result 1223_022205_weapons-breath (part, 03:01 UTC)
- branch: claude/fix-defeat-breath @ 2fbc6d7b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 2 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

Part A is GT3's (its own answer). **Part B is stopped and measures nothing, by the lane's word (025743): the driver stood nine seconds after every fall and so slept through the whole breath.** It is replaced by 1223_025743_weapons-breath3. What had run stands below for the record only.

B (void). `arm=staff bandages=4 still=1`; `with` = 2fbc6d7b, `without` = its parent a62d002e, driver of 2c4da24d in both:

| run | downs | by whom | alive at the end | seconds below | bandages, food |
|---|---|---|---|---|---|
| still_with_1 | 23 and still below | - | stopped after 1202 s in all | - | - |
| still_with_2 | 26 | Giant Spider 14, Goblin 2, Skeleton 10 | 0 of 7 | 542 | 4, 1 |
| still_without_1 | 78 and still below | - | stopped after 1202 s in all | - | - |

still_with_1: the CAREFUL line, the ROLL of its first two downs
```
   in hand wpn.blunt.staff, bar ["Spell staff x0", "Iron dagger x0", " x0", " x0", "Roll of bandages x4", "Heel of bread x1", " x0"]
   ROLL going down, he stands at (8196.4, 2.5, -14.0) in cell (414.3, 40.1, 127.6)
      barrow_skeleton_1 skeleton room  cell (138.0, 24.0, 622.0), 35.4 m off, way of 127 points, wall between true, idle aggro false, true: [&"alive", &"leads"]
      barrow_skeleton_2 skeleton room  cell (109.0, 24.0, 522.0), 31.2 m off, way of 115 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_giant_spider_3 giant_spider room room_3 cell (379.2, 40.0, 137.5), 2.3 m off, way of 10 points, wall between false, idle aggro true, true: [&"alive", &"awake"]
      barrow_giant_spider_4 giant_spider room room_3 cell (386.9, 40.0, 111.6), 2.0 m off, way of 8 points, wall between false, recover aggro true, true: [&"alive", &"awake"]
      barrow_goblin_tribe_5 goblin_tribe room room_2 cell (252.0, 40.0, 302.0), 14.9 m off, way of 57 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_6 goblin_tribe room room_2 cell (402.0, 40.0, 452.0), 20.3 m off, way of 83 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_7 goblin_tribe room room_2 cell (444.0, 40.0, 302.0), 11.1 m off, way of 58 points, wall between true, idle aggro false, true: [&"alive"]
   ROLL going down, he stands at (8196.101, 2.5, -13.9) in cell (409.4, 40.1, 129.9)
      barrow_skeleton_1 skeleton room  cell (138.0, 24.0, 622.0), 35.1 m off, way of 126 points, wall between true, idle aggro false, true: [&"alive", &"leads"]
      barrow_skeleton_2 skeleton room  cell (109.0, 24.0, 522.0), 30.9 m off, way of 114 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_giant_spider_3 giant_spider room room_3 cell (380.2, 40.0, 138.1), 1.9 m off, way of 8 points, wall between false, recover aggro true, true: [&"alive", &"awake"]
      barrow_giant_spider_4 giant_spider room room_3 cell (382.5, 40.0, 106.4), 2.2 m off, way of 8 points, wall between false, windup aggro true, true: [&"alive", &"awake", &"lunging"]
      barrow_goblin_tribe_5 goblin_tribe room room_2 cell (252.0, 40.0, 302.0), 14.6 m off, way of 56 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_6 goblin_tribe room room_2 cell (402.0, 40.0, 452.0), 20.1 m off, way of 82 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_7 goblin_tribe room room_2 cell (444.0, 40.0, 302.0), 11.0 m off, way of 57 points, wall between true, idle aggro false, true: [&"alive"]
```

still_with_2: the CAREFUL line, the ROLL of its first two downs
```
CAREFUL {"alive":0,"alive_after_round":1,"arm":"staff","bandages":4,"blows_with_staff":0,"broken":0,"casts":11,"downs":26,"downs_by":{"Giant Spider":14,"Goblin":2,"Skeleton":10},"errors":0,"fights":[{"down":true,"hp0":86,"hp1":0,"secs":14.0},{"down":true,"hp0":13,"hp1":0,"secs":1.8},{"down":true,"hp0":12,"hp1":0,"secs":3.6},{"down":true,"hp0":13,"hp1":0,"secs":1.2},{"down":true,"hp0":13,"hp1":0,"secs":1.1},{"down":true,"hp0":22,"hp1":0,"secs":4.2},{"down":true,"hp0":13,"hp1":0,"secs":2.0},{"down":true,"hp0":26,"hp1":0,"secs":7.0},{"down":true,"hp0":26,"hp1":0,"secs":6.3},{"down":true,"hp0":27,"hp1":0,"secs":9.7},{"down":true,"hp0":27,"hp1":0,"secs":12.1},{"down":true,"hp0":27,"hp1":0,"secs":8.2},{"down":true,"hp0":27,"hp1":0,"secs":2.6},{"down":true,"hp0":27,"hp1":0,"secs":3.0},{"down":true,"hp0":40,"hp1":0,"secs":7.2},{"down":false,"hp0":27,"hp1":23,"secs":1.1},{"down":false,"hp0":87,"hp1":87,"secs":2.9},{"down":true,"hp0":87,"hp1":0,"secs":12.9},{"down":false,"hp0":29,"hp1":29,"secs":2.2},{"down":true,"hp0":49,"hp1":0,"secs":9.2},{"down":false,"hp0":27,"hp1":27,"secs":0.5},{"down":true,"hp0":27,"hp1":0,"secs":11.1},{"down":true,"hp0":40,"hp1":0,"secs":8.1},{"down":false,"hp0":26,"hp1":9,"secs":75.0},{"down":true,"hp0":9,"hp1":0,"secs":2.2},{"down":true,"hp0":26,"hp1":0,"secs":2.9},{"down":true,"hp0":40,"hp1":0,"secs":4.1},{"down":true,"hp0":26,"hp1":0,"secs":2.9},{"down":true,"hp0":40,"hp1":0,"secs":4.1},{"down":true,"hp0":26,"hp1":0,"secs":2.9},{"down":true,"hp0":40,"hp1":0,"secs":4.1},{"down":false,"hp0":26,"hp1":26,"secs":0.5}],"foes":7,"given_up":0,"hoard":{"awake_when_he_reaches_for_it":false,"hp0":27,"hp1":27,"leader_m":[7.0,7.0,7.0,7.0,7.0,7.0,7.0,7.0],"opened":true,"post_to_chest_m":5.8,"prompt":"[E] Open the chest","still_open":false,"woke_at_m":-1.0},"hurt_by":{"?":14.1,"Giant Spider":350.0,"Goblin":71.9,"Skeleton":223.2},"last_ones":["barrow_skeleton_1: fight, alive","barrow_skeleton_1: fight, dead"],"left":14,"longest_without_s":73.9,"secs":542.071,"still":true,"stood_back":0,"used":{"bandages":4,"food":1}}
   in hand wpn.blunt.staff, bar ["Spell staff x0", "Iron dagger x0", " x0", " x0", "Roll of bandages x4", "Heel of bread x1", " x0"]
   ROLL going down, he stands at (8196.5, 2.5, -14.0) in cell (415.2, 40.1, 128.0)
      barrow_skeleton_1 skeleton room  cell (138.0, 24.0, 622.0), 35.4 m off, way of 127 points, wall between true, idle aggro false, true: [&"alive", &"leads"]
      barrow_skeleton_2 skeleton room  cell (109.0, 24.0, 522.0), 31.2 m off, way of 115 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_giant_spider_3 giant_spider room room_3 cell (383.9, 40.0, 137.3), 2.0 m off, way of 9 points, wall between false, recover aggro true, true: [&"alive", &"awake"]
      barrow_giant_spider_4 giant_spider room room_3 cell (386.2, 40.0, 112.1), 2.1 m off, way of 8 points, wall between false, recover aggro true, true: [&"alive", &"awake"]
      barrow_goblin_tribe_5 goblin_tribe room room_2 cell (252.0, 40.0, 302.0), 14.9 m off, way of 57 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_6 goblin_tribe room room_2 cell (402.0, 40.0, 452.0), 20.3 m off, way of 83 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_7 goblin_tribe room room_2 cell (444.0, 40.0, 302.0), 11.0 m off, way of 58 points, wall between true, idle aggro false, true: [&"alive"]
   ROLL going down, he stands at (8196.7, 2.5, -13.9) in cell (419.3, 40.1, 129.9)
      barrow_skeleton_1 skeleton room  cell (138.0, 24.0, 622.0), 35.4 m off, way of 126 points, wall between true, idle aggro false, true: [&"alive", &"leads"]
      barrow_skeleton_2 skeleton room  cell (109.0, 24.0, 522.0), 31.3 m off, way of 114 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_giant_spider_3 giant_spider room room_3 cell (388.3, 40.0, 138.3), 2.0 m off, way of 8 points, wall between false, recover aggro true, true: [&"alive", &"awake"]
      barrow_giant_spider_4 giant_spider room room_3 cell (390.5, 40.0, 112.3), 2.1 m off, way of 8 points, wall between false, stalk aggro true, true: [&"alive", &"awake"]
      barrow_goblin_tribe_5 goblin_tribe room room_2 cell (252.0, 40.0, 302.0), 15.0 m off, way of 56 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_6 goblin_tribe room room_2 cell (402.0, 40.0, 452.0), 20.2 m off, way of 82 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_7 goblin_tribe room room_2 cell (444.0, 40.0, 302.0), 10.9 m off, way of 57 points, wall between true, idle aggro false, true: [&"alive"]
```

still_without_1: the CAREFUL line, the ROLL of its first two downs
```
   in hand wpn.blunt.staff, bar ["Spell staff x0", "Iron dagger x0", " x0", " x0", "Roll of bandages x4", "Heel of bread x1", " x0"]
   ROLL going down, he stands at (8197.0, 2.5, -13.9) in cell (423.3, 40.1, 130.4)
      barrow_skeleton_1 skeleton room  cell (138.0, 24.0, 622.0), 35.5 m off, way of 126 points, wall between true, idle aggro false, true: [&"alive", &"leads"]
      barrow_skeleton_2 skeleton room  cell (109.0, 24.0, 522.0), 31.4 m off, way of 114 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_giant_spider_3 giant_spider room room_3 cell (390.9, 40.0, 136.5), 2.1 m off, way of 9 points, wall between false, recover aggro true, true: [&"alive", &"awake"]
      barrow_giant_spider_4 giant_spider room room_3 cell (397.4, 40.0, 112.2), 2.0 m off, way of 7 points, wall between false, recover aggro true, true: [&"alive", &"awake"]
      barrow_goblin_tribe_5 goblin_tribe room room_2 cell (252.0, 40.0, 302.0), 15.2 m off, way of 56 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_6 goblin_tribe room room_2 cell (402.0, 40.0, 452.0), 20.1 m off, way of 82 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_7 goblin_tribe room room_2 cell (444.0, 40.0, 302.0), 10.8 m off, way of 57 points, wall between true, idle aggro false, true: [&"alive"]
   ROLL going down, he stands at (8194.8, 2.5, -13.6) in cell (389.0, 40.2, 134.7)
      barrow_skeleton_1 skeleton room  cell (138.0, 24.0, 622.0), 34.3 m off, way of 125 points, wall between true, idle aggro false, true: [&"alive", &"leads"]
      barrow_skeleton_2 skeleton room  cell (109.0, 24.0, 522.0), 29.9 m off, way of 113 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_giant_spider_3 giant_spider room room_3 cell (419.4, 40.0, 145.9), 2.0 m off, way of 8 points, wall between false, recover aggro true, true: [&"alive", &"awake"]
      barrow_giant_spider_4 giant_spider room room_3 cell (418.3, 40.0, 121.4), 2.0 m off, way of 8 points, wall between false, stalk aggro false, true: [&"alive"]
      barrow_goblin_tribe_5 goblin_tribe room room_2 cell (252.0, 40.0, 302.0), 13.5 m off, way of 55 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_6 goblin_tribe room room_2 cell (402.0, 40.0, 452.0), 19.8 m off, way of 81 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_7 goblin_tribe room room_2 cell (444.0, 40.0, 302.0), 11.0 m off, way of 56 points, wall between true, idle aggro false, true: [&"alive"]
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| still_with_1 | **TIMEOUT** | 1202 | 2.5 |  |
| still_with_2 | PASS | 645 | 2.5 |  |
| still_without_1 | **TIMEOUT** | 1202 | 2.5 |  |

```
still_with_1
  [d2 08:43 +883m] (8181,13) DUNGEON:Hollowbone Barrow Hollowbone Barrow |  | after DOWN 23 => said ["The skeleton falls. You take: 3 × grave dust, 2 × grave dust.", "You get back on your feet. They give you a breath: step away, bind your wounds."] | { "pos": "(8181.2,1.5,12.8)", "hp": 40, "downed": false, "purse": 240, "clock": "d2 08:43", "dungeon": true, "swimming": false, "in_water": false, "carried": false, "view": "tp", "items": 22, "quests": ["Dusk on the Meadow Road"], "foes": 1, "panel": "", "on_floor": true, "ground": 10.5 } | prompt '' | panel '' |  | slow 11 ms
  . hp 40 IDLE back false on false guard true held false sees true | Skeleton attack 45 2.1 m, at (8179.6, 1.5, 14.4), he at (8181.0, 1.5, 13.0)
  . hp 40 WINDUP back false on false guard false held false sees true | Skeleton windup 45 1.9 m, at (8179.6, 1.5, 14.4), he at (8180.9, 1.5, 13.0)
  . hp 26 RECOVER back false on false guard false held false sees true | Skeleton windup 45 1.9 m, at (8179.7, 1.5, 14.3), he at (8181.1, 1.5, 12.9)
still_without_1
  barrow_goblin_tribe_6 goblin_tribe room room_2 cell (173.1, 24.0, 569.5), 1.4 m off, way of 8 points, wall between false, attack aggro true, true: [&"alive", &"awake"]
  barrow_goblin_tribe_7 goblin_tribe room room_2 cell (161.5, 24.0, 567.3), 1.7 m off, way of 7 points, wall between false, attack aggro true, true: [&"alive", &"awake"]
  [d2 08:40 +880m] (8182,12) DUNGEON:Hollowbone Barrow Hollowbone Barrow |  | (ten-minute mark) => doing:  | GOAL '(no goal line in this build)' | prompt '' | panel '' | hp 26->40 | slow 25 ms
  [d2 08:44 +884m] (8181,13) DUNGEON:Hollowbone Barrow Hollowbone Barrow |  | after DOWN 78 => said ["The spider spits a rope of silk. It clings to your legs.", "You get back on your feet."] | { "pos": "(8181.4,1.5,12.6)", "hp": 0, "downed": true, "purse": 150, "clock": "d2 08:44", "dungeon": true, "swimming": false, "in_water": false, "carried": false, "view": "tp", "items": 12, "quests": ["Dusk on the Meadow Road"], "foes": 7, "panel": "", "on_floor": true, "ground": 10.0 } | prompt '' | panel '' | hp 40->0 | slow 18 ms
```

To come: still_with_3, still_without_2, still_without_3
