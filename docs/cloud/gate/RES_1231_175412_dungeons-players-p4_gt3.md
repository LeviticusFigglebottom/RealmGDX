# Result 1231_175412_dungeons-players-p4_gt3 (part, 4 to come, 17:59 UTC, by GT3)
- branch: claude/prod-dungeons-trial2-p4 @ 7cd5331a7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: duel2_plain_reader, duel2_steps_out, duel2_stranger, site_film.** Whoever takes one of these: name it in your RES file, and it leaves this list.

```
TABLE game out1 reader new won 10 of 10   [duel2_plain_reader]
```

**roost.gd of the commit does not run to its end:** line 16 casts `SiteLive.site(p).get("puzzles")` to an Array and it is none, then nothing more comes and it never quits; I stopped it. `MY_COPY_roost` is the same file with that one line printing the value as it is; nothing else changed.

**Why the marked spot in the roost cannot be reached:** before the riddles are laid the level has no violation; after `SitePuzzlePieces.lay` it has one, UNREACHABLE_POINT set_piece:L0R04 (908, 24, 396). In the picture below that spot, the middle of the room, lies inside a solid block: about 38 voxels wide, 36 to 40 deep, from the floor up to somewhere between 9 and 16; all round it is reached. The riddle of that room is pz0, `mirror_beam`. So the riddle's pieces are laid over the point of the burnt army. (The cause is read from before and after, not tried by moving either.)


**Every line, whole, of the runs that have ended:**

MY_COPY_roost
```
  before the riddles: []
  puzzles { &"format": "realm-site-puzzles", &"version": 1, &"site_id": "site_11", &"plan_digest": "0e6ad1b459c19c7788b435d631f071eb36828c8bb106429d666a0c13fa1b5d1a", &"puzzles": [{ &"id": "pz0", &"family": "mirror_beam", &"model": "beam", &"room": "L0R04", &"level": 0, &"complexity": 2, &"main": false, &"spine": false, &"params": { &"w": 4, &"h": 4, &"src_row": 3, &"mirrors": [[3, 1], [3, 3], [0, 2]], &"pillars": [], &"recv": ["e", 1] }, &"state": { &"v": [1, 1, 1], &"solved": false, &"via": "", &"force": 0, &"skipped": false }, &"start": [1, 1, 1], &"goal": { &"exit": ["e", 1] }, &"actions": ["turn", "reset", "cast", "skip"], &"solutions": [{ &"via": "logic", &"cost": { &"time": 2 }, &"steps": ["turn:0", "turn:1"] }, { &"via": "magic", &"cost": { &"time": 1, &"tag": "heat", &"spells": ["kindle", "ember_dart", "heat_metal", "flame_gout"] }, &"steps": ["cast:heat"] }], &"alts": { &"magic": { &"tags": ["heat", "holy"] } }, &"skip": { &"method": "pry_the_shutter", &"price": { "noise": 56, "reward_loss": 0.31 }, &"effect": "opens_reward_lost", &"methods": { "carry_a_flame": { &"price": { "time": 75, "item": "light_source" }, &"effect": "opens" }, "pry_the_shutter": { &"price": { "noise": 56, "reward_loss": 0.31 }, &"effect": "opens_reward_lost" } } }, &"clues": [{ &"key": "puzzle.mirror_beam.clue.goal", &"args": { &"a": "e", &"b": 2 }, &"room": "L1R04", &"level": 1 }], &"opens": { &"kind": "cache" }, &"grade": 2, &"length": 2, &"text": { &"name": "puzzle.mirror_beam.name", &"intro": "puzzle.mirror_beam.intro", &"solved": "puzzle.mirror_beam.solved", &"args": { &"a": "e" } } }, { &"id": "pz1", &"family": "many_way_lock", &"model": "lock", &"room": "L1R05", &"level": 1, &"complexity": 3, &"main": false, &"spine": false, &"params": { &"key_room": "L2R03" }, &"state": { &"v": [0, 0], &"solved": false, &"via": "", &"force": 0, &"skipped": false }, &"start": [0, 0], &"goal": { &"open": true }, &"actions": ["take_key", "use_key", "force", "skill", "cast", "skip"], &"solutions": [{ &"via": "logic", &"cost": { &"time": 2 }, &"steps": ["take_key", "use_key"] }, { &"via": "force", &"cost": { &"noise": 60, &"time": 3 }, &"steps": ["force", "force", "force"] }, { &"via": "magic", &"cost": { &"time": 1, &"tag": "stone", &"spells": ["stone_fist", "tremor", "stone_plug", "stair_of_stone"] }, &"steps": ["cast:stone"] }, { &"via": "skill", &"cost": { &"time": 2, &"skill": "lockpicking", &"dc": 11 }, &"steps": ["skill:11"] }], &"alts": { &"force": { &"hits": 3, &"noise_per_hit": 20 }, &"magic": { &"tags": ["stone", "heat", "rot"] }, &"skill": { &"skill": "lockpicking", &"dc": 11, &"fail_noise": 25 } }, &"skip": { &"method": "take_the_hinges", &"price": { "time": 90, "noise": 30 }, &"effect": "opens", &"methods": { "take_the_hinges": { &"price": { "time": 90, "noise": 30 }, &"effect": "opens" } } }, &"clues": [{ &"key": "puzzle.many_way_lock.clue.key", &"args": {  }, &"room": "L2R03", &"level": 2 }], &"opens": { &"kind": "reward", &"reward": "relic", &"secret": false }
ROOST tier 3 levels 3 ok false ["UNREACHABLE_POINT:set_piece:L0R04@(908, 24, 396)"]
  room { &"id": "L0R04", &"lo": (816, 24, 304), &"hi": (1000, 92, 488), &"floor_y": 24, &"shape": "blob", &"role": "set_piece", &"purpose": "burnt_army", &"zone": 0, &"depth": 1, &"kind": "set_piece", &"exits": [(816, 24, 396), (908, 24, 304)], &"centre": (908, 24, 396) }
  point { &"kind": "set_piece", &"purpose": "burnt_army", &"pos": (908, 24, 396), &"room": "L0R04" } origin (0, 0, 0)
  z-40 ooooooooooooooooooooooooooooooooooooooooo
  z-36 ooooooooooooooooooooooooooooooooooooooooo
  z-32 ooooooooooooooooooooooooooooooooooooooooo
  z-28 ooooooooooooooooooooooooooooooooooooooooo
  z-24 ooooooooo______________________oooooooooo
  z-20 oooooooo__####################__ooooooooo
  z-16 oooooooo__####################__ooooooooo
  z-12 oooooooo__####################__ooooooooo
  z-8 oooooooo__####################__ooooooooo
  z-4 oooooooo__####################__ooooooooo
  z+0 oooooooo__####################__ooooooooo
  z+4 oooooooo__####################__ooooooooo
  z+8 oooooooo__####################__ooooooooo
  z+12 oooooooo__####################__ooooooooo
  z+16 oooooooo__####################__ooooooooo
  z+20 oooooooo________________________ooooooooo
  z+24 ooooooooooooooooooooooooooooooooooooooooo
  z+28 ooooooooooooooooooooooooooooooooooooooooo
  z+32 ooooooooooooooooooooooooooooooooooooooooo
  z+36 ooooooooooooooooooooooooooooooooooooooooo
  z+40 ooooooooooooooooooooooooooooooooooooooooo
  y-14 ###############################
  y-10 ###############################
  y-6 ###############################
  y-3 ###############################
  y-2 ###############################
  y-1 ###############################
  y+0 ......##################.......
  y+1 ......##################.......
  y+2 ......##################.......
  y+3 ......##################.......
  y+4 ......##################.......
  y+8 ......##################.......
  y+16 ...............................
```

roost
```
  before the riddles: []
SCRIPT ERROR: Invalid cast: could not convert value to 'Array'.
          at: _run (res://world/dungeons/db/tools/roost.gd:16)
          GDScript backtrace (most recent call first):
              [0] _run (res://world/dungeons/db/tools/roost.gd:16)
```

1 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| MY_COPY_roost | PASS | 47 | 3.6 | 2 |
| roost | **red** | 80 | 3.6 | 2 |

roost:
```
SCRIPT ERROR: Invalid cast: could not convert value to 'Array'.
```
