# Result 1223_014358_weapons-careful7 (part, GT4)
- game: claude/trial-s4b-next @ 9685a4aa in a scratch clone, driver game/tests/qa/pt2 from claude/pt-barrow-careful 58739cd05; Godot 4.8-beta5 Linux headless (no GPU), real time, own XDG_DATA_HOME, two runs at a time
- 6 of 14 runs done

**The driver needs one word more on this candidate.** As it came all runs end at once with `CAREFUL did not get in`: since 073d6f857 `anchors.dungeon_portal` is only a point on the green, and the way down is `anchors.barrow_mouth` (valley_world.gd:612). In the scratch clone line 38 of pt_barrow_careful.gd reads `anchors.barrow_mouth`; nothing else is changed. `pt_barrow.gd:66` has the same old word.

GT4 also added two prints (no change of what he does): `GT4 long: ...` when no blow has fallen for 15 s, and `GT4 left: ...` for every foe alive at the end; from the second own run on.

**So far:** in every run that asked, the one foe "left" is the same: `barrow_skeleton_1` in `hero_room`, never woken (`awake` false to the end). He walks the round of the rooms and passes without waking it; every foe that came for him is dead. So "1 left" here means he got through all that met him, and the driver ended by itself. The runs own1, staff1 and sword1 ended before that print was in; there too one was left. **Only the staff that stands still does badly: 24 downs in still1.**

| run | who | end | downs | by whom | bandages, food used | lowest health after a fight | longest fight | below, s | casts begun, left, broken, given up, longest without a spell | stood still |
|---|---|---|---|---|---|---|---|---|---|---|
| own1 | own (the quick start's steel sword, one bread) | **round of the rooms ended**, 1 of 7 left | 0 | - | 0, 1 | 24 | 75.0 s | 234 | - | 1 fights to the time limit without a loss of health |
| staff1 | staff | **round of the rooms ended**, 1 of 7 left | 3 | Goblin 3 | 4, 1 | 0 | 75.2 s | 523 | 17, 18, 0, 0, 72.5 s | 4 fights to the time limit without a loss of health |
| staff2 | staff | **round of the rooms ended**, 1 of 7 left | 0 | - | 4, 1 | 58 | 8.7 s | 77 | 15, 16, 1, 0, 2.6 s | no |
| still1 | staff, still | **round of the rooms ended**, 2 of 7 left | 24 | Giant Spider 15, Goblin 7, Skeleton 2 | 4, 0 | 0 | 13.8 s | 392 | 5, 5, 0, 0, 13.8 s | no |
| sword1 | sword | **round of the rooms ended**, 1 of 7 left | 0 | - | 4, 1 | 65 | 16.4 s | 85 | - | no |
| sword2 | sword | **round of the rooms ended**, 1 of 7 left | 0 | - | 4, 1 | 43 | 16.1 s | 85 | - | no |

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

staff2: exit 0, 188 s in all, 2 beside at the start, SCRIPT ERROR 0
```
   in hand wpn.blunt.staff, bar ["Spell staff x0", "Iron dagger x0", " x0", " x0", "Roll of bandages x4", "Heel of bread x1", " x0"]
    TOAST [d1 18:27 +27m] You bind your wounds with a roll of bandages.
    TOAST [d1 18:28 +28m] You eat: heel of bread.
    TOAST [d1 18:31 +31m] You bind your wounds with a roll of bandages.
    TOAST [d1 18:44 +44m] You bind your wounds with a roll of bandages.
GT4 left: { &"id": "barrow_skeleton_1", &"uid": 1, &"species": "skeleton", &"display_name": "Skeleton", &"room_id": "hero_room", &"hoard": "crypt_hoard", &"cell": (138.0, 24.0, 622.0), &"home": (138.0, 24.0, 622.0), &"yaw": -0.3753, &"alive": true, &"awake": false, &"hold_t": 0.0, &"windup_s": 0.7, &"attack_t": -1.0, &"hurt_t": -1.0, &"corpse_t": -1.0, &"hurt_by_slot": -1, &"reach_m": 1.2, &"radius": 0.36, &"front_m": 0.0, &"age": "", &"figure": "skeleton_risen", &"size_k": 1.0, &"height_m": 0.0, &"coat": 0, &"leads": true, &"seen_t": -1.0, &"swing_n": 0, &"pace": 1.0, &"arena": "", &"events_seen": 0, &"ai_steps": 0, &"loot_rolled": false, &"mm_index": -1, &"rise_s": 20.0, &"rise_at": -1.0, &"risen": false, &"bones_broken": false, &"rise_anim_t": -1.0, &"lurk": false, &"special": "", &"special_slot": -1, &"web_cool_t": 0.0, &"burn_acc": 0.0, &"recover_s": 0.8, &"reel_s": 1.2, &"reel_t": 0.0, &"reel_kind": "", &"poise": 48.0, &"max_poise": 48.0, "lost_t": -1.0 }; he at (8178.502, 1.509132, 6.849127)
CAREFUL {"alive":1,"arm":"staff","bandages":4,"blows_with_staff":0,"broken":1,"casts":15,"downs":0,"downs_by":{},"errors":0,"fights":[{"down":false,"hp0":86,"hp1":68,"secs":2.9},{"down":false,"hp0":79,"hp1":61,"secs":2.7},{"down":false,"hp0":81,"hp1":58,"secs":8.7},{"down":false,"hp0":98,"hp1":98,"secs":3.7},{"down":false,"hp0":98,"hp1":98,"secs":4.0}],"foes":7,"given_up":0,"hurt_by":{"?":14.1,"Giant Spider":33.0,"Goblin":12.0},"left":16,"longest_without_s":2.6,"secs":76.774,"still":false,"stood_back":861,"used":{"bandages":4,"food":1}}
```

still1: exit 0, 510 s in all, 2 beside at the start, SCRIPT ERROR 0
```
   in hand wpn.blunt.staff, bar ["Spell staff x0", "Iron dagger x0", " x0", " x0", "Roll of bandages x4", "Heel of bread x1", " x0"]
    TOAST [d1 18:52 +52m] You bind your wounds with a roll of bandages.
    TOAST [d1 18:55 +55m] You eat: heel of bread.
  [d1 19:10 +70m] (8193,-15) DUNGEON:Hollowbone Barrow Hollowbone Barrow |  | after DOWN 3 => said ["You eat: heel of bread.", "Silk lashes about your legs. The spider is weaving you in.", "You get back on your feet.", "Silk lashes about your legs. The spider is weaving you in.", "You are caught fast in the web."] | { "pos": "(8193.1,2.5,-15.1)", "hp": 0, "downed": true, "purse": 150, "clock": "d1 19:10", "dungeon": true, "swimming": false, "in_water": false, "carried": false, "view": "tp", "items": 12, "quests": ["Dusk on the Meadow Road"], "foes": 7, "panel": "", "on_floor": true, "ground": 7.5 } | prompt '' | panel '' |  | slow 14 ms
GT4 left: { &"id": "barrow_skeleton_1", &"uid": 1, &"species": "skeleton", &"display_name": "Skeleton", &"room_id": "hero_room", &"hoard": "crypt_hoard", &"cell": (138.0, 24.0, 622.0), &"home": (138.0, 24.0, 622.0), &"yaw": -0.3753, &"alive": true, &"awake": false, &"hold_t": 0.0, &"windup_s": 0.7, &"attack_t": -1.0, &"hurt_t": -1.0, &"corpse_t": -1.0, &"hurt_by_slot": -1, &"reach_m": 1.2, &"radius": 0.36, &"front_m": 0.0, &"age": "", &"figure": "skeleton_risen", &"size_k": 1.0, &"height_m": 0.0, &"coat": 0, &"leads": true, &"seen_t": -1.0, &"swing_n": 0, &"pace": 1.0, &"arena": "", &"events_seen": 0, &"ai_steps": 0, &"loot_rolled": false, &"mm_index": -1, &"rise_s": 20.0, &"rise_at": -1.0, &"risen": false, &"bones_broken": false, &"rise_anim_t": -1.0, &"lurk": false, &"special": "", &"special_slot": -1, &"web_cool_t": 0.0, &"burn_acc": 0.0, &"recover_s": 0.8, &"reel_s": 1.2, &"reel_t": 0.0, &"reel_kind": "", &"poise": 48.0, &"max_poise": 48.0, "lost_t": -1.0 }; he at (8178.507, 1.509321, 6.834876)
GT4 left: { &"id": "barrow_skeleton_2", &"uid": 2, &"species": "skeleton", &"display_name": "Skeleton", &"room_id": "hero_room", &"hoard": "crypt_hoard", &"cell": (130.0, 24.0, 442.0), &"home": (109.0, 24.0, 522.0), &"yaw": 0.92866420122963, &"alive": true, &"awake": false, &"hold_t": 0.0, &"windup_s": 0.7, &"attack_t": -1.0, &"hurt_t": -1.0, &"corpse_t": -1.0, &"hurt_by_slot": 0, &"reach_m": 1.2, &"radius": 0.36, &"front_m": 0.0, &"age": "", &"figure": "skeleton_risen", &"size_k": 1.0, &"height_m": 0.0, &"coat": 0, &"leads": false, &"seen_t": -1.0, &"swing_n": 12, &"pace": 1.0, &"arena": "", &"events_seen": 12, &"ai_steps": 64, &"loot_rolled": false, &"mm_index": -1, &"rise_s": 20.0, &"rise_at": -1.0, &"risen": false, &"bones_broken": false, &"rise_anim_t": -1.0, &"lurk": false, &"special": "", &"special_slot": -1, &"web_cool_t": 0.0, &"burn_acc": 0.0, &"recover_s": 0.8, &"reel_s": 1.2, &"reel_t": 0.0, &"reel_kind": "", &"poise": 48.0, &"max_poise": 48.0, "lost_t": -1.0, "look_at": 378.051186839906, "still_at": (129.5294, 24.0, 414.6225), "still_t": 377.701186839906, "round": false, "behind_s": 0.0, "last_hero": (130.1328, 24.14914, 440.6866), "blows": 8, "side": &"right", &"windup_at": 377.701186839906, &"lunging": false, "astray": false }; he at (8178.507, 1.509321, 6.834876)
CAREFUL {"alive":2,"arm":"staff","bandages":4,"blows_with_staff":0,"broken":0,"casts":5,"downs":24,"downs_by":{"Giant Spider":15,"Goblin":7,"Skeleton":2},"errors":0,"fights":[{"down":true,"hp0":86,"hp1":0,"secs":11.5},{"down":true,"hp0":38,"hp1":0,"secs":3.5},{"down":true,"hp0":75,"hp1":0,"secs":8.4},{"down":true,"hp0":25,"hp1":0,"secs":2.2},{"down":true,"hp0":38,"hp1":0,"secs":2.9},{"down":true,"hp0":38,"hp1":0,"secs":3.0},{"down":true,"hp0":40,"hp1":0,"secs":5.0},{"down":true,"hp0":27,"hp1":0,"secs":7.0},{"down":true,"hp0":26,"hp1":0,"secs":5.3},{"down":true,"hp0":40,"hp1":0,"secs":11.4},{"down":true,"hp0":40,"hp1":0,"secs":11.2},{"down":true,"hp0":40,"hp1":0,"secs":13.8},{"down":true,"hp0":40,"hp1":0,"secs":10.7},{"down":true,"hp0":38,"hp1":0,"secs":9.3},{"down":true,"hp0":25,"hp1":0,"secs":3.2},{"down":false,"hp0":38,"hp1":30,"secs":4.4},{"down":true,"hp0":30,"hp1":0,"secs":7.6},{"down":true,"hp0":40,"hp1":0,"secs":4.5}],"foes":7,"given_up":0,"hurt_by":{"?":14.1,"Giant Spider":339.4,"Goblin":207.3,"Skeleton":40.4},"left":5,"longest_without_s":13.8,"secs":392.413,"still":true,"stood_back":0,"used":{"bandages":4,"food":0}}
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

sword2: exit 0, 202 s in all, 2 beside at the start, SCRIPT ERROR 0
```
   in hand wpn.blade.arming, bar ["Iron arming sword x0", "Iron dagger x0", " x0", " x0", "Roll of bandages x4", "Heel of bread x1", " x0"]
    TOAST [d1 18:27 +27m] You bind your wounds with a roll of bandages.
    TOAST [d1 18:28 +28m] You eat: heel of bread.
    TOAST [d1 18:33 +33m] You bind your wounds with a roll of bandages.
    TOAST [d1 18:47 +47m] You bind your wounds with a roll of bandages.
GT4 left: { &"id": "barrow_skeleton_1", &"uid": 1, &"species": "skeleton", &"display_name": "Skeleton", &"room_id": "hero_room", &"hoard": "crypt_hoard", &"cell": (138.0, 24.0, 622.0), &"home": (138.0, 24.0, 622.0), &"yaw": -0.3753, &"alive": true, &"awake": false, &"hold_t": 0.0, &"windup_s": 0.7, &"attack_t": -1.0, &"hurt_t": -1.0, &"corpse_t": -1.0, &"hurt_by_slot": -1, &"reach_m": 1.2, &"radius": 0.36, &"front_m": 0.0, &"age": "", &"figure": "skeleton_risen", &"size_k": 1.0, &"height_m": 0.0, &"coat": 0, &"leads": true, &"seen_t": -1.0, &"swing_n": 0, &"pace": 1.0, &"arena": "", &"events_seen": 0, &"ai_steps": 0, &"loot_rolled": false, &"mm_index": -1, &"rise_s": 20.0, &"rise_at": -1.0, &"risen": false, &"bones_broken": false, &"rise_anim_t": -1.0, &"lurk": false, &"special": "", &"special_slot": -1, &"web_cool_t": 0.0, &"burn_acc": 0.0, &"recover_s": 0.8, &"reel_s": 1.2, &"reel_t": 0.0, &"reel_kind": "", &"poise": 48.0, &"max_poise": 48.0, "lost_t": -1.0 }; he at (8177.997, 1.509348, 7.766449)
CAREFUL {"alive":1,"arm":"sword","bandages":4,"blows_with_staff":0,"broken":0,"casts":0,"downs":0,"downs_by":{},"errors":0,"fights":[{"down":false,"hp0":86,"hp1":70,"secs":3.2},{"down":false,"hp0":81,"hp1":60,"secs":4.3},{"down":false,"hp0":80,"hp1":43,"secs":16.1},{"down":false,"hp0":83,"hp1":82,"secs":4.5},{"down":false,"hp0":82,"hp1":67,"secs":6.3}],"foes":7,"given_up":0,"hurt_by":{"?":14.1,"Giant Spider":23.2,"Goblin":38.5,"Skeleton":14.1},"left":0,"longest_without_s":0.0,"secs":84.864,"still":false,"stood_back":164,"used":{"bandages":4,"food":1}}
```
