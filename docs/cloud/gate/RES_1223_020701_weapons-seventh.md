# Result 1223_020701_weapons-seventh (final, GT4)
- branch: claude/pt-barrow-careful @ 2aed1338, own checkout; Godot 4.8-beta5 Linux headless (no GPU), real time, own XDG_DATA_HOME, two at a time (beside the first ones the last runs of 014358)
- 3 of 9 runs (sword_hoard is 1223_020934's, driver of 2c4da24d) done

**1. The seventh can be reached, fights and dies.** After the round of the rooms `barrow_skeleton_1` alone was left; he walked to it, fought it for 10.5 s (health 49 to 19) and it was dead: 0 of 7 alive, 0 downs, 109 s below.
**The chest (1223_020934, run `sword_hoard`): the leader does not wake.** He reached the hero's chest and opened it (`opened` true); `barrow_skeleton_1` stood asleep 6.7 m away through all eight looks (`woke_at_m` -1). It woke only when he walked up to it, fought for 16.5 s and died: again 0 of 7 left, 0 downs.

**2. The staff, first run (staff1): he and the seventh skeleton stand and look at each other to the end.** The round of the rooms went without a down; then, 4.0 m from `barrow_skeleton_1`, he cast without a pause for ten minutes (states WINDUP, ACTIVE, RECOVER in turn, `sees true`) and **not one spell took a point off it** (64 from first to last), while it stayed in "stalk" at (8179.6, 1.5, 14.4) and never came nearer. He stood at (8180.2, 1.5, 10.4), just before the stone that offers "Read the stone" at (8179, 11). The sword runs killed the same skeleton at the same place by walking up to it. So two questions for the lane: what do his spells strike at 4 m (the driver's ray to 0.6 m above its feet is free), and why does it not come. The run is stopped at 1200 s, so it has no CAREFUL line.

**Final: three of nine runs.** staff 2 to 4 and wayfarer 1 to 3 are replaced by 1223_031154_weapons-wayfarer2, by the lane's word. The stand-off of staff1 is explained: on seed 11 that skeleton had no way round the bier (1223_024947, 1223_030604), and 143437a9 mends it.


| run | alive after the round | alive at the end | the last ones | downs (by) | bandages, food | lowest health after a fight | longest fight s | fights to the 75 s limit | below s | casts begun, left, broken, given up, longest without |
|---|---|---|---|---|---|---|---|---|---|---|
| staff1 | no CAREFUL line (stopped at 1200 s) | | | | | | | | |
| sword | 1 | **0** of 7 | barrow_skeleton_1: fight, dead | 0 (-) | 4, 1 | 19 | 23.8 | 0 | 109 | - |
| sword_hoard | 1 | **0** of 7 | barrow_skeleton_1: fight, dead | 0 (-) | 4, 1 | 37 | 19.5 | 0 | 118 | - |

Below: the CAREFUL lines whole, every ROLL block, and the last twelve `. hp` lines before each ROLL of a long fight or a down.

## staff1: exit -9, stopped at 1200 s, 1203 s in all
```
   in hand wpn.blunt.staff, bar ["Spell staff x0", "Iron dagger x0", " x0", " x0", "Roll of bandages x4", "Heel of bread x1", " x0"]
   ROLL on coming in, he stands at (8205.8, 2.5, -14.0) in cell (564.5, 40.0, 128.5)
      barrow_skeleton_1 skeleton room  cell (138.0, 24.0, 622.0), 40.8 m off, way of 156 points, wall between true, idle aggro false, true: [&"alive", &"leads"]
      barrow_skeleton_2 skeleton room  cell (109.0, 24.0, 522.0), 37.6 m off, way of 144 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_giant_spider_3 giant_spider room room_3 cell (351.0, 40.0, 142.0), 13.4 m off, way of 55 points, wall between false, not among the foes, true: [&"alive", &"lurk"]
      barrow_giant_spider_4 giant_spider room room_3 cell (342.0, 40.0, 104.0), 14.0 m off, way of 57 points, wall between false, not among the foes, true: [&"alive", &"lurk"]
      barrow_goblin_tribe_5 goblin_tribe room room_2 cell (252.0, 40.0, 302.0), 22.3 m off, way of 86 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_6 goblin_tribe room room_2 cell (402.0, 40.0, 452.0), 22.6 m off, way of 89 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_7 goblin_tribe room room_2 cell (444.0, 40.0, 302.0), 13.2 m off, way of 82 points, wall between true, idle aggro false, true: [&"alive"]
   ROLL after the round of the rooms, he stands at (8178.5, 1.5, 6.9) in cell (128.0, 24.1, 461.7)
      barrow_skeleton_1 skeleton room  cell (138.0, 24.0, 622.0), 10.0 m off, way of 28 points, wall between true, idle aggro false, true: [&"alive", &"leads"]
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 RECOVER back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 ACTIVE back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 ACTIVE back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   ROLL after a long fight, he stands at (8180.2, 1.5, 10.4) in cell (154.5, 24.1, 517.6)
      barrow_skeleton_1 skeleton room  cell (146.0, 24.0, 582.0), 4.1 m off, way of 14 points, wall between false, stalk aggro true, true: [&"alive", &"awake", &"leads"]
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   ROLL after a long fight, he stands at (8180.2, 1.5, 10.4) in cell (155.0, 24.1, 518.0)
      barrow_skeleton_1 skeleton room  cell (146.0, 24.0, 582.0), 4.0 m off, way of 14 points, wall between false, stalk aggro true, true: [&"alive", &"awake", &"leads"]
   . hp 94 ACTIVE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 ACTIVE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   ROLL after a long fight, he stands at (8180.2, 1.5, 10.4) in cell (155.3, 24.1, 518.0)
      barrow_skeleton_1 skeleton room  cell (146.0, 24.0, 582.0), 4.0 m off, way of 14 points, wall between false, stalk aggro true, true: [&"alive", &"awake", &"leads"]
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   ROLL after a long fight, he stands at (8180.2, 1.5, 10.4) in cell (155.5, 24.1, 518.0)
      barrow_skeleton_1 skeleton room  cell (146.0, 24.0, 582.0), 4.0 m off, way of 14 points, wall between false, stalk aggro true, true: [&"alive", &"awake", &"leads"]
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   ROLL after a long fight, he stands at (8180.2, 1.5, 10.3) in cell (155.7, 24.1, 517.0)
      barrow_skeleton_1 skeleton room  cell (146.0, 24.0, 582.0), 4.1 m off, way of 14 points, wall between false, stalk aggro true, true: [&"alive", &"awake", &"leads"]
   . hp 94 RECOVER back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 RECOVER back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 RECOVER back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 RECOVER back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 RECOVER back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 ACTIVE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   ROLL after a long fight, he stands at (8180.2, 1.5, 10.4) in cell (155.6, 24.1, 518.1)
      barrow_skeleton_1 skeleton room  cell (146.0, 24.0, 582.0), 4.0 m off, way of 14 points, wall between false, stalk aggro true, true: [&"alive", &"awake", &"leads"]
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 RECOVER back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 RECOVER back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 RECOVER back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 ACTIVE back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 ACTIVE back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 ACTIVE back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   ROLL after a long fight, he stands at (8180.2, 1.5, 10.3) in cell (155.9, 24.1, 516.9)
      barrow_skeleton_1 skeleton room  cell (146.0, 24.0, 582.0), 4.1 m off, way of 14 points, wall between false, stalk aggro true, true: [&"alive", &"awake", &"leads"]
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 RECOVER back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   ROLL after a long fight, he stands at (8180.2, 1.5, 10.4) in cell (155.7, 24.1, 518.1)
      barrow_skeleton_1 skeleton room  cell (146.0, 24.0, 582.0), 4.0 m off, way of 14 points, wall between false, stalk aggro true, true: [&"alive", &"awake", &"leads"]
   . hp 94 ACTIVE back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 ACTIVE back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   ROLL after a long fight, he stands at (8180.2, 1.5, 10.3) in cell (155.9, 24.1, 516.9)
      barrow_skeleton_1 skeleton room  cell (146.0, 24.0, 582.0), 4.1 m off, way of 14 points, wall between false, stalk aggro true, true: [&"alive", &"awake", &"leads"]
   . hp 94 RECOVER back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 RECOVER back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 RECOVER back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 RECOVER back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 RECOVER back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 RECOVER back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   ROLL after a long fight, he stands at (8180.2, 1.5, 10.4) in cell (155.7, 24.1, 518.1)
      barrow_skeleton_1 skeleton room  cell (146.0, 24.0, 582.0), 4.0 m off, way of 14 points, wall between false, stalk aggro true, true: [&"alive", &"awake", &"leads"]
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 RECOVER back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   ROLL after a long fight, he stands at (8180.2, 1.5, 10.4) in cell (155.8, 24.1, 518.1)
      barrow_skeleton_1 skeleton room  cell (146.0, 24.0, 582.0), 4.0 m off, way of 14 points, wall between false, stalk aggro true, true: [&"alive", &"awake", &"leads"]
   . hp 94 RECOVER back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 RECOVER back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 RECOVER back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 RECOVER back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 RECOVER back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 RECOVER back false on false guard false held false sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.1 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.3)
   ROLL after a long fight, he stands at (8180.2, 1.5, 10.3) in cell (156.0, 24.1, 516.9)
      barrow_skeleton_1 skeleton room  cell (146.0, 24.0, 582.0), 4.1 m off, way of 14 points, wall between false, stalk aggro true, true: [&"alive", &"awake", &"leads"]
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 WINDUP back false on false guard false held true sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   . hp 94 IDLE back false on false guard false held false sees true | Skeleton stalk 64 4.0 m, at (8179.6, 1.5, 14.4), he at (8180.2, 1.5, 10.4)
   ROLL after a long fight, he stands at (8180.2, 1.5, 10.4) in cell (155.8, 24.1, 518.0)
      barrow_skeleton_1 skeleton room  cell (146.0, 24.0, 582.0), 4.0 m off, way of 14 points, wall between false, stalk aggro true, true: [&"alive", &"awake", &"leads"]
```

## sword: exit 0, 224 s in all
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
   . hp 94 RECOVER back false on false guard true held false sees true | Goblin enrage 16 1.4 m, at (8192.9, 2.5, -5.8), he at (8193.2, 2.5, -7.2)
   . hp 82 IDLE back true on false guard false held false sees true | Goblin enrage 16 1.5 m, at (8192.9, 2.5, -6.8), he at (8193.4, 2.5, -8.2)
   . hp 82 IDLE back true on false guard false held false sees true | Goblin enrage 16 1.6 m, at (8193.101, 2.5, -8.0), he at (8193.9, 2.5, -9.400001)
   . hp 81 BLOCK back false on false guard true held false sees true | Goblin windup 16 1.7 m, at (8193.101, 2.5, -9.2), he at (8194.5, 2.5, -10.2)
   . hp 80 BLOCK back false on false guard true held false sees true | Goblin windup 60 1.7 m, at (8193.4, 2.5, -8.900001), he at (8194.601, 2.5, -10.2)
   . hp 69 HITSTUN back false on false guard true held false sees true | Goblin recover 16 1.5 m, at (8193.101, 2.5, -10.3), he at (8194.7, 2.5, -10.3)
   . hp 57 HITSTUN back false on false guard true held false sees true | Goblin recover 60 1.6 m, at (8193.7, 2.5, -9.3), he at (8194.9, 2.5, -10.4)
   . hp 46 HITSTUN back false on false guard true held false sees true | Goblin recover 16 1.6 m, at (8193.0, 2.5, -10.5), he at (8194.601, 2.5, -10.0)
   . hp 35 HITSTUN back false on false guard false held false sees true | Goblin recover 34 1.6 m, at (8193.0, 2.5, -9.2), he at (8194.2, 2.5, -10.4)
   . hp 35 IDLE back false on false guard false held false sees true | Goblin windup 11 1.4 m, at (8192.7, 2.5, -9.0), he at (8193.8, 2.5, -10.0)
   . hp 35 IDLE back false on false guard false held false sees true | Goblin flee 11 1.4 m, at (8193.4, 2.5, -8.6), he at (8193.8, 2.5, -10.0)
   . hp 35 IDLE back false on false guard false held false sees true | Goblin flee 11 1.4 m, at (8193.3, 2.5, -8.6), he at (8193.8, 2.5, -10.0)
   ROLL after a long fight, he stands at (8193.601, 2.5, -9.6) in cell (370.1, 40.2, 198.7)
      barrow_skeleton_1 skeleton room  cell (138.0, 24.0, 622.0), 30.2 m off, way of 109 points, wall between true, idle aggro false, true: [&"alive", &"leads"]
      barrow_skeleton_2 skeleton room  cell (109.0, 24.0, 522.0), 26.0 m off, way of 97 points, wall between true, idle aggro false, true: [&"alive"]
      barrow_goblin_tribe_6 goblin_tribe room room_2 cell (402.0, 40.0, 452.0), 16.0 m off, way of 65 points, wall between true, idle aggro false, true: [&"alive"]
    TOAST [d1 19:31 +91m] The bones twitch on the flagstones. Smash them or burn them, or they will rise.
   ROLL after the round of the rooms, he stands at (8178.0, 1.5, 7.8) in cell (119.9, 24.1, 476.3)
      barrow_skeleton_1 skeleton room  cell (138.0, 24.0, 622.0), 9.2 m off, way of 24 points, wall between true, idle aggro false, true: [&"alive", &"leads"]
    TOAST [d1 19:42 +102m] The bones twitch on the flagstones. Smash them or burn them, or they will rise.
   ROLL at the end, he stands at (8179.9, 1.5, 12.8) in cell (151.0, 24.2, 556.6)
   worn at the end ["wpn.blade.arming", "shd.heater", "wpn.short.dagger", "arm.gambeson", "arm.spaulders", "clo.hose", "arm.boots", "arm.gloves", "kit.waterskin", "kit.bedroll", "kit.mourning_ribbon", "wpn.blade.arming", "kit.salted_provisions", "clo.hose", "clo.cloak", "shiny_hoard", "stolen_tools", "shiny_hoard", "shiny_hoard", "shiny_hoard", "shiny_hoard", "grave_goods", "grave_goods", "grave_goods", "grave_goods", "grave_goods"]; still alive []
CAREFUL {"alive":0,"alive_after_round":1,"arm":"sword","bandages":4,"blows_with_staff":0,"broken":0,"casts":0,"downs":0,"downs_by":{},"errors":0,"fights":[{"down":false,"hp0":86,"hp1":69,"secs":5.3},{"down":false,"hp0":79,"hp1":75,"secs":3.3},{"down":false,"hp0":95,"hp1":35,"secs":23.8},{"down":false,"hp0":75,"hp1":63,"secs":4.3},{"down":false,"hp0":63,"hp1":49,"secs":5.8},{"down":false,"hp0":49,"hp1":19,"secs":10.5}],"foes":7,"given_up":0,"hurt_by":{"?":2.6,"Giant Spider":20.2,"Goblin":72.2,"Skeleton":43.4},"last_ones":["barrow_skeleton_1: fight, dead"],"left":0,"longest_without_s":0.0,"secs":108.821,"still":false,"stood_back":205,"used":{"bandages":4,"food":1}}
```

## sword_hoard: exit 0, 230 s in all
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
    TOAST [d1 19:26 +86m] The bones twitch on the flagstones. Smash them or burn them, or they will rise.
   ROLL after the round of the rooms, he stands at (8178.0, 1.5, 7.8) in cell (119.9, 24.1, 476.3)
      barrow_skeleton_1 skeleton room  cell (138.0, 24.0, 622.0), 9.2 m off, way of 24 points, wall between true, idle aggro false, true: [&"alive", &"leads"]
   HOARD { "post_to_chest_m": 5.8, "woke_at_m": -1.0, "opened": true, "hp0": 68, "prompt": "[E] Open the chest", "awake_when_he_reaches_for_it": false, "leader_m": [6.7, 6.7, 6.7, 6.7, 6.7, 6.7, 6.7, 6.7], "hp1": 68, "still_open": false }
    TOAST [d1 19:42 +102m] The bones knit together, and the skeleton rises again.
    TOAST [d1 19:44 +104m] The bones twitch on the flagstones. Smash them or burn them, or they will rise.
   ROLL at the end, he stands at (8180.3, 1.5, 11.1) in cell (156.6, 24.1, 529.8)
   worn at the end ["wpn.blade.arming", "shd.heater", "wpn.short.dagger", "arm.gambeson", "arm.spaulders", "clo.hose", "arm.boots", "arm.gloves", "kit.waterskin", "kit.bedroll", "kit.mourning_ribbon", "wpn.blade.arming", "kit.salted_provisions", "clo.hose", "clo.cloak", "shiny_hoard", "stolen_tools", "shiny_hoard", "shiny_hoard", "shiny_hoard", "shiny_hoard", "wpn.blade.arming", "kit.healing_draught", "kit.healing_draught", "grave_goods", "grave_goods", "grave_goods", "grave_goods", "grave_goods"]; still alive []
CAREFUL {"alive":0,"alive_after_round":1,"arm":"sword","bandages":4,"blows_with_staff":0,"broken":0,"casts":0,"downs":0,"downs_by":{},"errors":0,"fights":[{"down":false,"hp0":86,"hp1":69,"secs":4.5},{"down":false,"hp0":79,"hp1":72,"secs":3.9},{"down":false,"hp0":92,"hp1":44,"secs":19.5},{"down":false,"hp0":84,"hp1":83,"secs":4.1},{"down":false,"hp0":83,"hp1":68,"secs":6.4},{"down":false,"hp0":68,"hp1":37,"secs":16.5}],"foes":7,"given_up":0,"hoard":{"awake_when_he_reaches_for_it":false,"hp0":68,"hp1":68,"leader_m":[6.7,6.7,6.7,6.7,6.7,6.7,6.7,6.7],"opened":true,"post_to_chest_m":5.8,"prompt":"[E] Open the chest","still_open":false,"woke_at_m":-1.0},"hurt_by":{"?":2.6,"Giant Spider":22.8,"Goblin":49.4,"Skeleton":45.1},"last_ones":["barrow_skeleton_1: fight, dead"],"left":0,"longest_without_s":0.0,"secs":118.123,"still":false,"stood_back":164,"used":{"bandages":4,"food":1}}
```
