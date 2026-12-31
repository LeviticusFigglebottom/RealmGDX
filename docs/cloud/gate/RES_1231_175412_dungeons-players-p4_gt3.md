# Result 1231_175412_dungeons-players-p4_gt3 (FINAL, 21:10 UTC, by GT3)
- branch: claude/prod-dungeons-trial2-p4 @ 7cd5331a7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```
TABLE game out1 reader new won 10 of 10   [duel2_plain_reader]
TABLE game out2 reader new won 10 of 10   [duel2_plain_reader]
TABLE game out1 reader new won 10 of 10   [duel2_steps_out]
TABLE game out2 reader new won 9 of 10   [duel2_steps_out]
TABLE game out1 reader new won 0 of 10   [duel2_stranger]
TABLE game out2 reader new won 0 of 10   [duel2_stranger]
```

**roost.gd of the commit does not run to its end:** line 16 casts `SiteLive.site(p).get("puzzles")` to an Array and it is none, then nothing more comes and it never quits; I stopped it. `MY_COPY_roost` is the same file with that one line printing the value as it is; nothing else changed.

**Why the marked spot in the roost cannot be reached:** before the riddles are laid the level has no violation; after `SitePuzzlePieces.lay` it has one, UNREACHABLE_POINT set_piece:L0R04 (908, 24, 396). In the picture below that spot, the middle of the room, lies inside a solid block: about 38 voxels wide, 36 to 40 deep, from the floor up to somewhere between 9 and 16; all round it is reached. The riddle of that room is pz0, `mirror_beam`. So the riddle's pieces are laid over the point of the burnt army. (The cause is read from before and after, not tried by moving either.)

**site_film ran to its end** ("FILM done"; the tool ends by killing itself, rc -9, which is no crash and no lack of memory). Its times are from a 4-core box without a GPU and with two other jobs beside it: numbers, no verdict.

**The players against the king:** plain_reader wins 10 of 10 with out1 and 10 of 10 with out2; steps_out and stranger in the table below. The lead's aim is about 7 of 10 for a good dodger who strikes in the openings.


**Every line, whole, of the runs that have ended:**

MY_COPY_roost
```
  before the riddles: []
  puzzles { &"format": "realm-site-puzzles", &"version": 1, &"site_id": "site_11", &"plan_digest": "0e6ad1b459c19c7788b435d631f071eb36828c8bb106429d666a0c13fa1b5d1a", &"puzzles": [{ &"id": "pz0", &"family": "mirror_beam", &"model": "beam", &"room": "L0R04", &"level": 0, &"complexity": 2, &"main": false, &"spine": false, &"params": { &"w": 4, &"h": 4, &"src_row": 3, &"mirrors": [[3, 1], [3, 3], [0, 2]], &"pillars": [], &"recv": ["e", 1] }, &"state": { &"v": [1, 1, 1], &"solved": false, &"via": "", &"force": 0, &"skipped": false }, &"start": [1, 1, 1], &"goal": { &"exit": ["e", 1] }, &"actions": ["turn", "reset", "cast", "skip"], &"solutions": [{ &"via": "logic", &"cost": { &"time": 2 }, &"steps": ["turn:0", "turn:1"] }, { &"via": "magic", &"cost": { &"time": 1, &"tag": "heat", &"spells": ["kindle", "ember_dart", "heat_metal", "flame_gout"] }, &"steps": ["cast:heat"] }], &"alts": { &"magic": { &"tags": ["heat", "holy"] } }, &"skip": { &"method": "pry_the_shutter", &"price": { "noise": 56, "reward_loss": 0.31 }, &"effect": "opens_reward_lost", &"methods": { "carry_a_flame": { &"price": { "time": 75, "item": "light_source" }, &"effect": "opens" }, "pry_the_shutter": { &"price": { "noise": 56, "reward_loss": 0.31 }, &"effect": "opens_reward_lost" } } }, &"clues": [{ &"key": "puzzle.mirror_beam.clue.goal", &"args": { &"a": "e", &"b": 2 }, &"room": "L1R04", &"level": 1 }], &"opens": { &"kind": "cache" }, &"grade": 2, &"length": 2, &"text": { &"name": "puzzle.mirror_beam.name", &"intro": "puzzle.mirror_beam.intro", &"solved": "puzzle.mirror_beam.solved", &"args": { &"a": "e" } } }, { &"id": "pz1", &"family": "many_way_lock", &"model": "lock", &"room": "L1R05", &"level": 1, &"complexity": 3, &"main": false, &"spine": false, &"params": { &"key_room": "L2R03" }, &"state": { &"v": [0, 0], &"solved": false, &"via": "", &"force": 0, &"skipped": false }, &"start": [0, 0], &"goal": { &"open": true }, &"actions": ["take_key", "use_key", "force", "skill", "cast", "skip"], &"solutions": [{ &"via": "logic", &"cost": { &"time": 2 }, &"steps": ["take_key", "use_key"] }, { &"via": "force", &"cost": { &"noise": 60, &"time": 3 }, &"steps": ["force", "force", "force"] }, { &"via": "magic", &"cost": { &"time": 1, &"tag": "stone", &"spells": ["stone_fist", "tremor", "stone_plug", "stair_of_stone"] }, &"steps": ["cast:stone"] }, { &"via": "skill", &"cost": { &"time": 2, &"skill": "lockpicking", &"dc": 11 }, &"steps": ["skill:11"] }], &"alts": { &"force": { &"hits": 3, &"noise_per_hit": 20 }, &"magic": { &"tags": ["stone", "heat", "rot"] }, &"skill": { &"skill": "lockpicking", &"dc": 11, &"fail_noise": 25 } }, &"skip": { &"method": "take_the_hinges", &"price": { "time": 90, "noise": 30 }, &"effect": "opens", &"methods": { "take_the_hinges": { &"price": { "time": 90, "noise": 30 }, &"effect": "opens" } } }, &"clues": [{ &"key": "puzzle.many_way_lock.clue.key", &"args": {  }, &"room": "L2R03", &"level": 2 }], &"opens": { &"kind": "reward", &"reward": "relic", &"secret": false }, &"grade": 1, &"length": 2, &"text": { &"name": "puzzle.many_way_lock.name", &"intro": "puzzle.many_way_lock.intro", &"solved": "puzzle.many_way_lock.solved", &"args": {  } } }, { &"id": "pz2", &"family": "statue_push", &"model": "push", &"room": "L2R04", &"level": 2, &"complexity": 2, &"main": false, &"spine": false, &"params": { &"w": 5, &"h": 5, &"walls": [0, 7, 17], &"plate": 23 }, &"state": { &"v": [22, 18], &"solved": false, &"via": "", &"force": 0, &"skipped": false }, &"start": [22, 18], &"goal": { &"plate": 23 }, &"actions": ["move", "reset", "skill", "cast", "skip"], &"solutions": [{ &"via": "logic", &"cost": { &"time": 6 }, &"steps": ["move:e", "move:e", "move:n", "move:n", "move:w", "move:s"] }, { &"via": "magic", &"cost": { &"time": 1, &"tag": "stone", &"spells": ["stone_fist", "tremor", "stone_plug", "stair_of_stone"] }, &"steps": ["cast:stone"] }, { &"via": "skill", &"cost": { &"time": 2, &"skill": "strength", &"dc": 14 }, &"steps": ["skill:14"] }], &"alts": { &"magic": { &"tags": ["stone", "air"] }, &"skill": { &"skill": "strength", &"dc": 14, &"fail_noise": 25 } }, &"skip": { &"method": "topple_it", &"price": { "noise": 69, "reward_loss": 0.25 }, &"effect": "opens_reward_lost", &"methods": { "topple_it": { &"price": { "noise": 69, "reward_loss": 0.25 }, &"effect": "opens_reward_lost" } } }, &"clues": [{ &"key": "puzzle.statue_push.clue.goal", &"args": {  }, &"room": "L2R04", &"level": 2 }], &"opens": { &"kind": "reward", &"reward": "hoard", &"secret": false }, &"grade": 2, &"length": 6, &"text": { &"name": "puzzle.statue_push.name", &"intro": "puzzle.statue_push.intro", &"solved": "puzzle.statue_push.solved", &"args": {  } } }, { &"id": "pz3", &"family": "brazier_ring", &"model": "flip_ring", &"room": "L2R05", &"level": 2, &"complexity": 2, &"main": false, &"spine": false, &"params": { &"links": [[4, 0, 1], [0, 1, 2], [1, 2, 3], [2, 3, 4], [3, 4, 0]] }, &"state": { &"v": [1, 0, 1, 0, 0], &"solved": false, &"via": "", &"force": 0, &"skipped": false }, &"start": [1, 0, 1, 0, 0], &"goal": { &"all_lit": true }, &"actions": ["light", "reset", "cast", "skip"], &"solutions": [{ &"via": "logic", &"cost": { &"time": 3 }, &"steps": ["light:0", "light:1", "light:2"] }, { &"via": "magic", &"cost": { &"time": 1, &"tag": "heat", &"spells": ["kindle", "ember_dart", "heat_metal", "flame_gout"] }, &"steps": ["cast:heat"] }], &"alts": { &"magic": { &"tags": ["heat", "air"] } }, &"skip": { &"method": "burn_through", &"price": { "damage": 13 }, &"effect": "opens", &"methods": { "burn_through": { &"price": { "damage": 13 }, &"effect": "opens" }, "smother_all": { &"price": { "time": 63, "noise": 25 }, &"effect": "opens" } } }, &"clues": [{ &"key": "puzzle.brazier_ring.clue.rule", &"args": {  }, &"room": "L2R05", &"level": 2 }], &"opens": { &"kind": "reward", &"reward": "hoard", &"secret": false }, &"grade": 2, &"length": 3, &"text": { &"name": "puzzle.brazier_ring.name", &"intro": "puzzle.brazier_ring.intro", &"solved": "puzzle.brazier_ring.solved", &"args": { &"n": 5 } } }] }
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

duel2_plain_reader
```
DUEL game out1 reader new seed 7: WON 28 s king 0% hero 80% phase 2 kit 0 king's { "parried": 2, "dodged": 6, "blocked": 1 } hurt by { "king:heavy": 2.2, "barrow_skeleton_1": 17.6 } n { "king:heavy": 1, "barrow_skeleton_1": 3 }
DUEL game out1 reader new seed 1: WON 37 s king 0% hero 51% phase 2 kit 3 king's { "hit": 4, "parried": 4, "blocked": 1, "dodged": 2 } hurt by { "king:": 51.4, "king:heavy": 31.0, "barrow_skeleton_1": 76.2 } n { "king:": 3, "king:heavy": 2, "barrow_skeleton_1": 9 }
DUEL game out1 reader new seed 2: WON 25 s king 0% hero 55% phase 2 kit 0 king's { "parried": 3, "blocked": 3, "dodged": 1, "hit": 2 } hurt by { "king:": 39.2, "king:heavy": 5.0 } n { "king:": 3, "king:heavy": 2 }
DUEL game out1 reader new seed 3: WON 28 s king 0% hero 85% phase 2 kit 0 king's { "parried": 5, "blocked": 3, "guard_break": 1 } hurt by { "king:heavy": 7.1, "barrow_skeleton_1": 7.8 } n { "king:heavy": 3, "barrow_skeleton_1": 1 }
DUEL game out1 reader new seed 4: WON 32 s king 0% hero 74% phase 2 kit 0 king's { "parried": 5, "blocked": 1, "dodged": 3 } hurt by { "king:": 1.4, "barrow_skeleton_1": 24.2 } n { "king:": 1, "barrow_skeleton_1": 3 }
DUEL game out1 reader new seed 5: WON 28 s king 0% hero 60% phase 2 kit 0 king's { "parried": 2, "hit": 2, "blocked": 2, "dodged": 4 } hurt by { "king:": 34.4, "king:heavy": 4.7 } n { "king:": 2, "king:heavy": 2 }
DUEL game out1 reader new seed 6: WON 29 s king 0% hero 44% phase 2 kit 0 king's { "dodged": 2, "parried": 4, "blocked": 2, "hit": 2 } hurt by { "king:heavy": 34.6, "king:": 19.2, "barrow_skeleton_1": 1.9 } n { "king:heavy": 3, "king:": 1, "barrow_skeleton_1": 1 }
DUEL game out1 reader new seed 8: WON 32 s king 0% hero 64% phase 2 kit 1 king's { "parried": 2, "blocked": 4, "dodged": 2, "hit": 2, "guard_break": 1 } hurt by { "king:": 19.9, "king:heavy": 35.0, "barrow_skeleton_1": 26.0 } n { "king:": 3, "king:heavy": 3, "barrow_skeleton_1": 4 }
DUEL game out1 reader new seed 9: WON 29 s king 0% hero 62% phase 2 kit 1 king's { "parried": 5, "blocked": 1, "dodged": 1, "hit": 2 } hurt by { "king:": 20.5, "barrow_skeleton_1": 32.4, "king:heavy": 29.9 } n { "king:": 2, "barrow_skeleton_1": 7, "king:heavy": 1 }
DUEL game out1 reader new seed 10: WON 28 s king 0% hero 75% phase 2 kit 1 king's { "dodged": 2, "parried": 3, "blocked": 3, "hit": 2 } hurt by { "king:heavy": 7.1, "king:": 36.5, "barrow_skeleton_1": 26.0 } n { "king:heavy": 3, "king:": 2, "barrow_skeleton_1": 4 }
TABLE game out1 reader new won 10 of 10
DUEL game out2 reader new seed 7: WON 46 s king 0% hero 75% phase 2 kit 1 king's { "parried": 4, "dodged": 2, "blocked": 1 } hurt by { "king:heavy": 2.2, "barrow_skeleton_2": 38.7, "barrow_skeleton_1": 28.4 } n { "king:heavy": 1, "barrow_skeleton_2": 7, "barrow_skeleton_1": 5 }
DUEL game out2 reader new seed 1: WON 56 s king 0% hero 41% phase 2 kit 3 king's { "hit": 3, "parried": 3, "blocked": 2, "dodged": 1 } hurt by { "king:": 54.2, "king:heavy": 4.6, "barrow_skeleton_2": 49.8, "barrow_skeleton_1": 60.0 } n { "king:": 3, "king:heavy": 2, "barrow_skeleton_2": 7, "barrow_skeleton_1": 12 }
DUEL game out2 reader new seed 2: WON 48 s king 0% hero 58% phase 2 kit 1 king's { "parried": 3, "blocked": 3, "guard_break": 1, "hit": 1, "dodged": 1 } hurt by { "king:": 20.1, "king:heavy": 5.0, "barrow_skeleton_2": 33.4, "barrow_skeleton_1": 28.0 } n { "king:": 2, "king:heavy": 2, "barrow_skeleton_2": 5, "barrow_skeleton_1": 8 }
DUEL game out2 reader new seed 3: WON 44 s king 0% hero 67% phase 2 kit 2 king's { "parried": 5, "blocked": 2, "hit": 2 } hurt by { "king:heavy": 34.6, "barrow_skeleton_1": 32.2, "king:": 19.8, "barrow_skeleton_2": 35.8 } n { "king:heavy": 3, "barrow_skeleton_1": 7, "king:": 1, "barrow_skeleton_2": 6 }
DUEL game out2 reader new seed 4: WON 41 s king 0% hero 66% phase 2 kit 0 king's { "parried": 4, "blocked": 3, "dodged": 2 } hurt by { "barrow_skeleton_1": 10.3, "king:": 2.8, "barrow_skeleton_2": 17.7, "king:heavy": 2.5 } n { "barrow_skeleton_1": 2, "king:": 2, "barrow_skeleton_2": 3, "king:heavy": 1 }
DUEL game out2 reader new seed 5: WON 64 s king 0% hero 6% phase 2 kit 5 king's { "parried": 3, "hit": 3, "blocked": 2, "dodged": 1 } hurt by { "king:": 34.4, "king:heavy": 34.6, "barrow_skeleton_2": 84.4, "barrow_skeleton_1": 90.4 } n { "king:": 2, "king:heavy": 3, "barrow_skeleton_2": 13, "barrow_skeleton_1": 13 }
DUEL game out2 reader new seed 6: WON 61 s king 0% hero 42% phase 2 kit 5 king's { "dodged": 2, "parried": 4, "blocked": 2, "hit": 2 } hurt by { "king:heavy": 33.5, "king:": 17.8, "barrow_skeleton_1": 82.2, "barrow_skeleton_2": 74.3 } n { "king:heavy": 3, "king:": 1, "barrow_skeleton_1": 12, "barrow_skeleton_2": 11 }
DUEL game out2 reader new seed 8: WON 48 s king 0% hero 42% phase 2 kit 0 king's { "parried": 4, "blocked": 2, "guard_break": 1 } hurt by { "king:": 1.4, "king:heavy": 2.5, "barrow_skeleton_2": 37.9, "barrow_skeleton_1": 15.5 } n { "king:": 1, "king:heavy": 1, "barrow_skeleton_2": 7, "barrow_skeleton_1": 2 }
DUEL game out2 reader new seed 9: WON 57 s king 0% hero 56% phase 2 kit 1 king's { "parried": 3, "blocked": 2, "guard_break": 1 } hurt by { "barrow_skeleton_1": 16.5, "king:": 2.8, "barrow_skeleton_2": 68.8 } n { "barrow_skeleton_1": 2, "king:": 2, "barrow_skeleton_2": 14 }
DUEL game out2 reader new seed 10: WON 60 s king 0% hero 41% phase 2 kit 1 king's { "dodged": 3, "parried": 1, "blocked": 2, "hit": 2 } hurt by { "king:heavy": 4.7, "king:": 37.2, "barrow_skeleton_2": 51.6, "barrow_skeleton_1": 10.0 } n { "king:heavy": 2, "king:": 2, "barrow_skeleton_2": 11, "barrow_skeleton_1": 2 }
TABLE game out2 reader new won 10 of 10
```

duel2_steps_out
```
DUEL game out1 reader new seed 7: WON 36 s king 0% hero 67% phase 2 kit 2 king's { "hit": 4, "dodged": 4, "guard_break": 1, "parried": 2 } hurt by { "king:": 67.9, "king:sweep": 30.0, "barrow_skeleton_1": 24.1 } n { "king:": 3, "king:sweep": 1, "barrow_skeleton_1": 3 }
DUEL game out1 reader new seed 1: WON 34 s king 0% hero 27% phase 2 kit 5 king's { "hit": 7, "dodged": 4 } hurt by { "king:": 104.9, "barrow_skeleton_1": 58.0, "king:heavy": 60.0 } n { "king:": 5, "barrow_skeleton_1": 6, "king:heavy": 2 }
DUEL game out1 reader new seed 2: WON 30 s king 0% hero 58% phase 2 kit 2 king's { "hit": 4, "dodged": 2, "parried": 1 } hurt by { "king:": 89.6, "barrow_skeleton_1": 41.6 } n { "king:": 4, "barrow_skeleton_1": 4 }
DUEL game out1 reader new seed 3: WON 46 s king 0% hero 46% phase 2 kit 4 king's { "dodged": 3, "hit": 5, "missed": 2, "guard_break": 1, "parried": 3 } hurt by { "king:": 72.8, "king:heavy": 60.0, "barrow_skeleton_1": 51.1 } n { "king:": 3, "king:heavy": 2, "barrow_skeleton_1": 5 }
DUEL game out1 reader new seed 4: WON 36 s king 0% hero 61% phase 2 kit 2 king's { "dodged": 6, "hit": 4, "parried": 1 } hurt by { "king:heavy": 26.7, "king:": 52.6, "barrow_skeleton_1": 49.6 } n { "king:heavy": 1, "king:": 3, "barrow_skeleton_1": 5 }
DUEL game out1 reader new seed 5: WON 45 s king 0% hero 38% phase 2 kit 3 king's { "dodged": 8, "hit": 4, "blocked": 1, "parried": 2 } hurt by { "king:": 76.1, "barrow_skeleton_1": 65.3, "king:heavy": 30.0 } n { "king:": 4, "barrow_skeleton_1": 7, "king:heavy": 1 }
DUEL game out1 reader new seed 6: WON 33 s king 0% hero 64% phase 2 kit 2 king's { "hit": 4, "dodged": 2, "parried": 4 } hurt by { "king:": 93.7, "barrow_skeleton_1": 31.9 } n { "king:": 4, "barrow_skeleton_1": 4 }
DUEL game out1 reader new seed 8: WON 34 s king 0% hero 51% phase 2 kit 1 king's { "dodged": 4, "hit": 3, "guard_break": 1, "parried": 2 } hurt by { "king:": 60.0, "barrow_skeleton_1": 33.9 } n { "king:": 3, "barrow_skeleton_1": 3 }
DUEL game out1 reader new seed 9: WON 36 s king 0% hero 44% phase 2 kit 3 king's { "hit": 5, "dodged": 4, "parried": 1 } hurt by { "king:": 102.6, "barrow_skeleton_1": 62.8 } n { "king:": 5, "barrow_skeleton_1": 6 }
DUEL game out1 reader new seed 10: WON 34 s king 0% hero 37% phase 2 kit 3 king's { "hit": 6, "dodged": 3, "parried": 2 } hurt by { "king:": 100.9, "barrow_skeleton_1": 41.2, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 4, "king:heavy": 1 }
TABLE game out1 reader new won 10 of 10
DUEL game out2 reader new seed 7: WON 36 s king 0% hero 38% phase 2 kit 4 king's { "hit": 2, "dodged": 2, "blocked": 1, "parried": 1 } hurt by { "king:": 41.3, "barrow_skeleton_2": 62.3, "barrow_skeleton_1": 87.5 } n { "king:": 3, "barrow_skeleton_2": 6, "barrow_skeleton_1": 8 }
DUEL game out2 reader new seed 1: dead 18 s king 47% hero 0% phase 1 kit 1 king's { "hit": 3, "dodged": 2 } hurt by { "king:": 39.9, "barrow_skeleton_2": 13.8, "barrow_skeleton_1": 16.3, "king:heavy": 30.0 } n { "king:": 2, "barrow_skeleton_2": 2, "barrow_skeleton_1": 2, "king:heavy": 1 }
DUEL game out2 reader new seed 2: WON 44 s king 0% hero 36% phase 2 kit 5 king's { "hit": 3, "dodged": 2, "parried": 2, "guard_break": 1 } hurt by { "king:": 58.6, "barrow_skeleton_2": 98.3, "barrow_skeleton_1": 56.8 } n { "king:": 3, "barrow_skeleton_2": 11, "barrow_skeleton_1": 6 }
DUEL game out2 reader new seed 3: WON 33 s king 0% hero 65% phase 2 kit 1 king's { "dodged": 2, "hit": 2, "parried": 1 } hurt by { "king:": 24.7, "king:heavy": 30.0, "barrow_skeleton_1": 16.3, "barrow_skeleton_2": 8.3 } n { "king:": 1, "king:heavy": 1, "barrow_skeleton_1": 2, "barrow_skeleton_2": 1 }
DUEL game out2 reader new seed 4: WON 35 s king 0% hero 36% phase 2 kit 4 king's { "dodged": 3, "hit": 2, "guard_break": 1, "parried": 1 } hurt by { "king:heavy": 26.7, "king:": 14.9, "barrow_skeleton_1": 81.2, "barrow_skeleton_2": 70.8 } n { "king:heavy": 1, "king:": 1, "barrow_skeleton_1": 8, "barrow_skeleton_2": 7 }
DUEL game out2 reader new seed 5: WON 39 s king 0% hero 56% phase 2 kit 2 king's { "dodged": 6, "hit": 3, "blocked": 1 } hurt by { "king:": 53.2, "barrow_skeleton_1": 42.4, "barrow_skeleton_2": 38.3 } n { "king:": 4, "barrow_skeleton_1": 4, "barrow_skeleton_2": 5 }
DUEL game out2 reader new seed 6: WON 34 s king 0% hero 8% phase 2 kit 5 king's { "hit": 6, "dodged": 3 } hurt by { "king:": 128.1, "barrow_skeleton_2": 61.2, "barrow_skeleton_1": 52.2 } n { "king:": 6, "barrow_skeleton_2": 6, "barrow_skeleton_1": 6 }
DUEL game out2 reader new seed 8: WON 44 s king 0% hero 29% phase 2 kit 5 king's { "dodged": 6, "hit": 1, "guard_break": 2 } hurt by { "king:": 24.7, "barrow_skeleton_2": 117.9, "barrow_skeleton_1": 78.2 } n { "king:": 1, "barrow_skeleton_2": 10, "barrow_skeleton_1": 8 }
DUEL game out2 reader new seed 9: WON 38 s king 0% hero 39% phase 2 kit 4 king's { "hit": 4, "dodged": 3, "parried": 1 } hurt by { "king:": 74.7, "barrow_skeleton_2": 66.0, "barrow_skeleton_1": 49.7 } n { "king:": 4, "barrow_skeleton_2": 7, "barrow_skeleton_1": 5 }
DUEL game out2 reader new seed 10: WON 39 s king 0% hero 26% phase 2 kit 5 king's { "hit": 4, "dodged": 3, "parried": 1 } hurt by { "king:": 91.4, "barrow_skeleton_2": 71.9, "barrow_skeleton_1": 60.4 } n { "king:": 4, "barrow_skeleton_2": 6, "barrow_skeleton_1": 7 }
TABLE game out2 reader new won 9 of 10
```

duel2_stranger
```
DUEL game out1 reader new seed 7: dead 19 s king 34% hero 0% phase 1 kit 2 king's { "hit": 5, "downed": 1 } hurt by { "king:": 119.2, "barrow_skeleton_1": 40.9, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 4, "king:heavy": 1 }
DUEL game out1 reader new seed 1: dead 19 s king 34% hero 0% phase 1 kit 2 king's { "hit": 5, "downed": 1 } hurt by { "king:": 119.2, "barrow_skeleton_1": 40.9, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 4, "king:heavy": 1 }
DUEL game out1 reader new seed 2: dead 19 s king 34% hero 0% phase 1 kit 2 king's { "hit": 5, "downed": 1 } hurt by { "king:": 119.2, "barrow_skeleton_1": 40.9, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 4, "king:heavy": 1 }
DUEL game out1 reader new seed 3: dead 19 s king 34% hero 0% phase 1 kit 2 king's { "hit": 5, "downed": 1 } hurt by { "king:": 119.2, "barrow_skeleton_1": 40.9, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 4, "king:heavy": 1 }
DUEL game out1 reader new seed 4: dead 19 s king 34% hero 0% phase 1 kit 2 king's { "hit": 5, "downed": 1 } hurt by { "king:": 119.2, "barrow_skeleton_1": 40.9, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 4, "king:heavy": 1 }
DUEL game out1 reader new seed 5: dead 19 s king 34% hero 0% phase 1 kit 2 king's { "hit": 5, "downed": 1 } hurt by { "king:": 119.2, "barrow_skeleton_1": 40.9, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 4, "king:heavy": 1 }
DUEL game out1 reader new seed 6: dead 19 s king 34% hero 0% phase 1 kit 2 king's { "hit": 5, "downed": 1 } hurt by { "king:": 119.2, "barrow_skeleton_1": 40.9, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 4, "king:heavy": 1 }
DUEL game out1 reader new seed 8: dead 19 s king 34% hero 0% phase 1 kit 2 king's { "hit": 5, "downed": 1 } hurt by { "king:": 119.2, "barrow_skeleton_1": 40.9, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 4, "king:heavy": 1 }
DUEL game out1 reader new seed 9: dead 19 s king 34% hero 0% phase 1 kit 2 king's { "hit": 5, "downed": 1 } hurt by { "king:": 119.2, "barrow_skeleton_1": 40.9, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 4, "king:heavy": 1 }
DUEL game out1 reader new seed 10: dead 19 s king 34% hero 0% phase 1 kit 2 king's { "hit": 5, "downed": 1 } hurt by { "king:": 119.2, "barrow_skeleton_1": 40.9, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 4, "king:heavy": 1 }
TABLE game out1 reader new won 0 of 10
DUEL game out2 reader new seed 7: dead 20 s king 21% hero 0% phase 2 kit 2 king's { "hit": 5 } hurt by { "king:": 103.5, "barrow_skeleton_2": 25.7, "barrow_skeleton_1": 15.8 } n { "king:": 5, "barrow_skeleton_2": 2, "barrow_skeleton_1": 2 }
DUEL game out2 reader new seed 1: dead 20 s king 21% hero 0% phase 2 kit 2 king's { "hit": 5 } hurt by { "king:": 103.5, "barrow_skeleton_2": 25.7, "barrow_skeleton_1": 15.8 } n { "king:": 5, "barrow_skeleton_2": 2, "barrow_skeleton_1": 2 }
DUEL game out2 reader new seed 2: dead 20 s king 21% hero 0% phase 2 kit 2 king's { "hit": 5 } hurt by { "king:": 103.5, "barrow_skeleton_2": 25.7, "barrow_skeleton_1": 15.8 } n { "king:": 5, "barrow_skeleton_2": 2, "barrow_skeleton_1": 2 }
DUEL game out2 reader new seed 3: dead 20 s king 21% hero 0% phase 2 kit 2 king's { "hit": 5 } hurt by { "king:": 103.5, "barrow_skeleton_2": 25.7, "barrow_skeleton_1": 15.8 } n { "king:": 5, "barrow_skeleton_2": 2, "barrow_skeleton_1": 2 }
DUEL game out2 reader new seed 4: dead 20 s king 21% hero 0% phase 2 kit 2 king's { "hit": 5 } hurt by { "king:": 103.5, "barrow_skeleton_2": 25.7, "barrow_skeleton_1": 15.8 } n { "king:": 5, "barrow_skeleton_2": 2, "barrow_skeleton_1": 2 }
DUEL game out2 reader new seed 5: dead 20 s king 21% hero 0% phase 2 kit 2 king's { "hit": 5 } hurt by { "king:": 103.5, "barrow_skeleton_2": 25.7, "barrow_skeleton_1": 15.8 } n { "king:": 5, "barrow_skeleton_2": 2, "barrow_skeleton_1": 2 }
DUEL game out2 reader new seed 6: dead 20 s king 21% hero 0% phase 2 kit 2 king's { "hit": 5 } hurt by { "king:": 103.5, "barrow_skeleton_2": 25.7, "barrow_skeleton_1": 15.8 } n { "king:": 5, "barrow_skeleton_2": 2, "barrow_skeleton_1": 2 }
DUEL game out2 reader new seed 8: dead 20 s king 21% hero 0% phase 2 kit 2 king's { "hit": 5 } hurt by { "king:": 103.5, "barrow_skeleton_2": 25.7, "barrow_skeleton_1": 15.8 } n { "king:": 5, "barrow_skeleton_2": 2, "barrow_skeleton_1": 2 }
DUEL game out2 reader new seed 9: dead 20 s king 21% hero 0% phase 2 kit 2 king's { "hit": 5 } hurt by { "king:": 103.5, "barrow_skeleton_2": 25.7, "barrow_skeleton_1": 15.8 } n { "king:": 5, "barrow_skeleton_2": 2, "barrow_skeleton_1": 2 }
DUEL game out2 reader new seed 10: dead 20 s king 21% hero 0% phase 2 kit 2 king's { "hit": 5 } hurt by { "king:": 103.5, "barrow_skeleton_2": 25.7, "barrow_skeleton_1": 15.8 } n { "king:": 5, "barrow_skeleton_2": 2, "barrow_skeleton_1": 2 }
TABLE game out2 reader new won 0 of 10
```

roost
```
  before the riddles: []
SCRIPT ERROR: Invalid cast: could not convert value to 'Array'.
          at: _run (res://world/dungeons/db/tools/roost.gd:16)
          GDScript backtrace (most recent call first):
              [0] _run (res://world/dungeons/db/tools/roost.gd:16)
```

site_film
```
FILM DARK light: dark false, 1748 frames, middle 4.2 ms, 99th 7.1, worst 133.8; script middle 64.8, worst 130.7; physics worst 5.3; foes awake 1
FILM DARK called: dark false, 1716 frames, middle 4.5 ms, 99th 9.1, worst 15.2; script middle 11.0, worst 14.0; physics worst 6.9; foes awake 1
FILM DARK dark: dark true, 1532 frames, middle 5.0 ms, 99th 8.7, worst 12.1; script middle 7.3, worst 24.8; physics worst 7.6; foes awake 1
FILM DARK dark_blows: dark false, 1521 frames, middle 5.0 ms, 99th 9.5, worst 22.5; script middle 8.0, worst 20.7; physics worst 8.8; foes awake 1
FILM DARK dark_ended: dark true, 1597 frames, middle 4.7 ms, 99th 8.9, worst 42.4; script middle 7.9, worst 38.3; physics worst 5.9; foes awake 1
```

5 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| MY_COPY_roost | PASS | 47 | 3.6 | 2 |
| duel2_plain_reader | PASS | 99 | 3.7 | 2 |
| duel2_steps_out | PASS | 86 | 3.7 | 2 |
| duel2_stranger | PASS | 77 | 3.7 | 2 |
| roost | **red** | 80 | 3.6 | 2 |
| site_film | PASS | 214 | 5.4 | 2 |

roost:
```
SCRIPT ERROR: Invalid cast: could not convert value to 'Array'.
```
