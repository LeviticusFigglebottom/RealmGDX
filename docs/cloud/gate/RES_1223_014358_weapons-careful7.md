# Result 1223_014358_weapons-careful7 (part, GT4)
- game: claude/trial-s4b-next @ 9685a4aa in a scratch clone, driver game/tests/qa/pt2 from claude/pt-barrow-careful 58739cd05; Godot 4.8-beta5 Linux headless (no GPU), real time, own XDG_DATA_HOME, two runs at a time
- 3 of 14 runs done

**The driver needs one word more on this candidate.** As it came all runs end at once with `CAREFUL did not get in`: since 073d6f857 `anchors.dungeon_portal` is only a point on the green, and the way down is `anchors.barrow_mouth` (valley_world.gd:612). In the scratch clone line 38 of pt_barrow_careful.gd reads `anchors.barrow_mouth`; nothing else is changed. `pt_barrow.gd:66` has the same old word.

GT4 also added two prints (no change of what he does): `GT4 long: ...` when no blow has fallen for 15 s, and `GT4 left: ...` for every foe alive at the end; from the second own-knife run on.

| run | who | end | downs | by whom | bandages, food used | lowest health after a fight | longest fight | below, s | casts begun, left, broken, given up, longest without a spell | stood still |
|---|---|---|---|---|---|---|---|---|---|---|
| own1 | own knife | **round of the rooms ended**, 1 of 7 left | 0 | - | 0, 1 | 24 | 75.0 s | 234 | - | 1 fights to the time limit without a loss of health |
| staff1 | staff | **round of the rooms ended**, 1 of 7 left | 3 | Goblin 3 | 4, 1 | 0 | 75.2 s | 523 | 17, 18, 0, 0, 72.5 s | 4 fights to the time limit without a loss of health |
| sword1 | sword | **round of the rooms ended**, 1 of 7 left | 0 | - | 4, 1 | 65 | 16.4 s | 85 | - | no |

The lines as printed:

own1: exit 0, 350 s in all, 1 beside at the start, SCRIPT ERROR 0
```
   in hand wpn.blade.arming, bar ["Steel arming sword x0", "Iron dagger x0", " x0", " x0", " x0", "Heel of bread x1", " x0"]
    TOAST [d1 18:30 +30m] You eat: heel of bread.
CAREFUL {"alive":1,"arm":"own","bandages":0,"blows_with_staff":0,"broken":0,"casts":0,"downs":0,"downs_by":{},"errors":0,"fights":[{"down":false,"hp0":86,"hp1":80,"secs":6.7},{"down":false,"hp0":70,"hp1":52,"secs":9.1},{"down":false,"hp0":52,"hp1":38,"secs":75.0},{"down":false,"hp0":38,"hp1":38,"secs":75.0},{"down":false,"hp0":38,"hp1":38,"secs":3.8},{"down":false,"hp0":38,"hp1":38,"secs":8.3},{"down":false,"hp0":38,"hp1":24,"secs":5.7}],"foes":7,"given_up":0,"hurt_by":{"?":2.6,"Giant Spider":22.6,"Goblin":14.6,"Skeleton":13.4},"left":0,"longest_without_s":0.0,"secs":233.756,"still":false,"stood_back":541,"used":{"bandages":0,"food":1}}
```

staff1: exit 0, 642 s in all, 1 beside at the start, SCRIPT ERROR 0
```
   in hand wpn.blunt.staff, bar ["Spell staff x0", "Iron dagger x0", " x0", " x0", "Roll of bandages x4", "Heel of bread x1", " x0"]
    TOAST [d1 18:28 +28m] You bind your wounds with a roll of bandages.
    TOAST [d1 18:32 +32m] You bind your wounds with a roll of bandages.
    TOAST [d1 18:33 +33m] You eat: heel of bread.
    TOAST [d1 23:56 +356m] You bind your wounds with a roll of bandages.
CAREFUL {"alive":1,"arm":"staff","bandages":4,"blows_with_staff":0,"broken":0,"casts":17,"downs":3,"downs_by":{"Goblin":3},"errors":0,"fights":[{"down":false,"hp0":86,"hp1":78,"secs":3.9},{"down":false,"hp0":84,"hp1":66,"secs":3.1},{"down":false,"hp0":90,"hp1":44,"secs":75.0},{"down":false,"hp0":44,"hp1":44,"secs":75.0},{"down":false,"hp0":44,"hp1":44,"secs":75.1},{"down":false,"hp0":44,"hp1":44,"secs":75.2},{"down":false,"hp0":44,"hp1":44,"secs":75.0},{"down":true,"hp0":32,"hp1":0,"secs":13.6},{"down":false,"hp0":57,"hp1":33,"secs":30.0},{"down":false,"hp0":33,"hp1":33,"secs":2.6},{"down":false,"hp0":33,"hp1":33,"secs":3.6}],"foes":7,"given_up":0,"hurt_by":{"?":4.4,"Giant Spider":33.3,"Goblin":81.0},"left":18,"longest_without_s":72.5,"secs":522.813,"still":false,"stood_back":2842,"used":{"bandages":4,"food":1}}
```

sword1: exit 0, 204 s in all, 0 beside at the start, SCRIPT ERROR 0
```
   in hand wpn.blade.arming, bar ["Iron arming sword x0", "Iron dagger x0", " x0", " x0", "Roll of bandages x4", "Heel of bread x1", " x0"]
    TOAST [d1 18:28 +28m] You bind your wounds with a roll of bandages.
    TOAST [d1 18:33 +33m] You bind your wounds with a roll of bandages.
    TOAST [d1 18:34 +34m] You eat: heel of bread.
    TOAST [d1 18:47 +47m] You bind your wounds with a roll of bandages.
    TOAST [d1 19:23 +83m] You bind your wounds with a roll of bandages.
CAREFUL {"alive":1,"arm":"sword","bandages":4,"blows_with_staff":0,"broken":0,"casts":0,"downs":0,"downs_by":{},"errors":0,"fights":[{"down":false,"hp0":86,"hp1":79,"secs":4.5},{"down":false,"hp0":85,"hp1":67,"secs":4.3},{"down":false,"hp0":91,"hp1":65,"secs":16.4},{"down":false,"hp0":85,"hp1":83,"secs":4.5},{"down":false,"hp0":83,"hp1":69,"secs":6.4}],"foes":7,"given_up":0,"hurt_by":{"?":2.6,"Giant Spider":23.7,"Goblin":28.0,"Skeleton":14.1},"left":0,"longest_without_s":0.0,"secs":85.32,"still":false,"stood_back":162,"used":{"bandages":4,"food":1}}
```
