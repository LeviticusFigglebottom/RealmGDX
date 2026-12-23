# Result 1223_020934_weapons-hoard (final, GT4)
- driver of 2c4da24d (it parses as it is) in the checkout of 2aed1338, game code the same; `arm=sword bandages=4`, once, three other real-time runs beside; exit 0

**The leader does not wake when the chest is opened.** `opened` true, and `barrow_skeleton_1` stayed asleep 6.7 m away through all eight looks (`woke_at_m` -1). Afterwards he went to it: 16.5 s of fight, health 68 to 37, dead. 0 of 7 left, 0 downs, 118 s below. SCRIPT ERROR 0.

```
   in hand wpn.blade.arming, bar ["Iron arming sword x0", "Iron dagger x0", " x0", " x0", "Roll of bandages x4", "Heel of bread x1", " x0"]
   ROLL on coming in, he stands at (8205.8, 2.5, -14.0) in cell (564.5, 40.0, 128.5)
      barrow_skeleton_1 skeleton room  cell (138.0, 24.0, 622.0), 40.8 m off, way of 156 points, wall between true, idle aggro false, true: [&"alive", &"leads"]
      barrow_skeleton_2 skeleton room  cell (109.0, 24.0, 522.0), 37.6 m off, way of 144 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_giant_spider_3 giant_spider room room_3 cell (351.0, 40.0, 142.0), 13.4 m off, way of 55 points, wall between false, not among the foes, true: [&"alive", &"lurk"]
      barrow_giant_spider_4 giant_spider room room_3 cell (342.0, 40.0, 104.0), 14.0 m off, way of 57 points, wall between false, not among the foes, true: [&"alive", &"lurk"]
      barrow_goblin_tribe_5 goblin_tribe room room_2 cell (252.0, 40.0, 302.0), 22.3 m off, way of 86 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_6 goblin_tribe room room_2 cell (402.0, 40.0, 452.0), 22.6 m off, way of 89 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_7 goblin_tribe room room_2 cell (444.0, 40.0, 302.0), 13.2 m off, way of 82 points, wall between true, idle aggro false, true: [&"alive"]
   ROLL after the round of the rooms, he stands at (8178.0, 1.5, 7.8) in cell (119.9, 24.1, 476.3)
      barrow_skeleton_1 skeleton room  cell (138.0, 24.0, 622.0), 9.2 m off, way of 24 points, wall between true, idle aggro false, true: [&"alive", &"leads"]
   HOARD { "post_to_chest_m": 5.8, "woke_at_m": -1.0, "opened": true, "hp0": 68, "prompt": "[E] Open the chest", "awake_when_he_reaches_for_it": false, "leader_m": [6.7, 6.7, 6.7, 6.7, 6.7, 6.7, 6.7, 6.7], "hp1": 68, "still_open": false }
   ROLL at the end, he stands at (8180.3, 1.5, 11.1) in cell (156.6, 24.1, 529.8)
   worn at the end ["wpn.blade.arming", "shd.heater", "wpn.short.dagger", "arm.gambeson", "arm.spaulders", "clo.hose", "arm.boots", "arm.gloves", "kit.waterskin", "kit.bedroll", "kit.mourning_ribbon", "wpn.blade.arming", "kit.salted_provisions", "clo.hose", "clo.cloak", "shiny_hoard", "stolen_tools", "shiny_hoard", "shiny_hoard", "shiny_hoard", "shiny_hoard", "wpn.blade.arming", "kit.healing_draught", "kit.healing_draught", "grave_goods", "grave_goods", "grave_goods", "grave_goods", "grave_goods"]; still alive []
CAREFUL {"alive":0,"alive_after_round":1,"arm":"sword","bandages":4,"blows_with_staff":0,"broken":0,"casts":0,"downs":0,"downs_by":{},"errors":0,"fights":[{"down":false,"hp0":86,"hp1":69,"secs":4.5},{"down":false,"hp0":79,"hp1":72,"secs":3.9},{"down":false,"hp0":92,"hp1":44,"secs":19.5},{"down":false,"hp0":84,"hp1":83,"secs":4.1},{"down":false,"hp0":83,"hp1":68,"secs":6.4},{"down":false,"hp0":68,"hp1":37,"secs":16.5}],"foes":7,"given_up":0,"hoard":{"awake_when_he_reaches_for_it":false,"hp0":68,"hp1":68,"leader_m":[6.7,6.7,6.7,6.7,6.7,6.7,6.7,6.7],"opened":true,"post_to_chest_m":5.8,"prompt":"[E] Open the chest","still_open":false,"woke_at_m":-1.0},"hurt_by":{"?":2.6,"Giant Spider":22.8,"Goblin":49.4,"Skeleton":45.1},"last_ones":["barrow_skeleton_1: fight, dead"],"left":0,"longest_without_s":0.0,"secs":118.123,"still":false,"stood_back":164,"used":{"bandages":4,"food":1}}
```
