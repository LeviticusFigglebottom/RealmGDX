# Result 1230_162248_dungeons_gt4 (final)
- branch: claude/prod-dungeons-r29; run on 9d4e9a2d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 3 not green; SCRIPT ERROR 0

**GT4 has all four points on 9d4e9a2da8.** To come: test_site_composer (killed by memory once, runs again), preset_check.

- (4) test_last_procession: green (98 s), 0 SCRIPT ERROR.
- **(2) test_site_puzzles_by_hand, REALM_PZ_PURE=1: 26 of 27, 0 SCRIPT ERROR (1075 s, up to three games beside it). PH4, PH5 and PH8 all green.** Red is PH1 alone, the known row, word for word as on the hub from before: "9801 tangles, every one has a way on -- s3_site_12 pz1 pressure_plates: [plate4, (0.0, 0.0)] refused in"; the place itself was played to its end there (PH6 s3_site_12).

PH4, PH5 and PH8, whole:
```
  [PASS] PH8 13 things say how they stand where the eye cannot tell, 69 are named until somebody has tried them -- []
  [PASS] PH4 115 things of 13 families have words and a shape -- []
  [PASS] PH5 the key is for what he looks at (the bells, 119 places, 1 more are inside the next thing) -- 0 wrong []
  [PASS] PH5 planted: with the elbow counting as before, another bell than the one he looks at rings -- 7 places
  [PASS] PH5 a blow rings the bell before him -- pz0/bell3 { &"v": [1], &"hold": -1, &"force": 0, "solved": false }
  [PASS] PH5 a blow the other way rings nothing
  [PASS] PH5 a wrong bell begins the verse again and says so -- Emmon is called. 0 / 5 names are told in their order.
  [PASS] PH5 an arrow rings it too -- pz0/bell3
  [PASS] PH5 what the other did stands, also after the level was left -- { &"v": [2], &"hold": -1, &"force": 0, "solved": false }
  [PASS] PH5 a save loaded in the middle has it as it was
  [PASS] PH5 the verse rung through solves it
  [PASS] PH4 planted: one bell without a prompt is found -- ["pz0/bell0"]
  [PASS] PH5 fire lights a cold brazier, water smothers it, a plain arrow does neither -- s1_site_2
  [PASS] PH5 planted: the torch put out, the words are the old ones -- [@interact] Strike a light to it
  [PASS] PH5 with a torch in his hand he lights it from the torch -- [@interact] Strike a light to it / [@interact] Light it from your torch
  [PASS] PH5 a thing let fall sinks the next plate; a foe on a sunken one gets the darts and all come up -- s1_site_8 3,12;0;0
  [PASS] PH5 the key is for what he looks at (levers of s2_site_2, 112 places, 8 more are inside the next thing) -- 0 wrong []
  [PASS] PH5 the needle stays where the last try left it, for whoever comes later -- s2_site_2 4 of 5, at -0.66
```
And the red one:
```
  [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_last_procession | - | PASS | 98 | 3.6 | 0 | - | 9d4e9a2d |
| test_site_puzzles_by_hand | - | RED (exit 1) | 1075 | 4.0 | 0 | - | 9d4e9a2d |
| test_site_composer, again | - | RED (exit 1) | 388 | 3.7 | 0 | - | 9d4e9a2d |
| preset_check | --ids=last_procession,made_bearers_fire_1,made_bearers_fire_2,made_undermining_1,made_undermining_2 | RED (exit 1) | 338 | 3.8 | 0 | - | 9d4e9a2d |

test_site_puzzles_by_hand, the failing lines:
```
  [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
SUMMARY: 26/27 PASS, 1 FAIL
```

test_site_composer, again, the failing lines:
```
  [FAIL] [CO2:made_undermining_1] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:60<64"]
SUMMARY: 53/54 PASS, 1 FAIL
```

preset_check, the failing lines:
```
  space: ["L0 FIGHT_ROOM_TIGHT:L0R07:60<64"]
  view: ok
  play: ok
== made_undermining_2 (seed 4242, mixed_forest): The Hanging Bridges, 16 rooms, 2 levels, digest 995a83e74ca2
  plan: ok
  built in 17246 ms, the end seen from 0 places in the first room
  walk: ok
  shortcut: ok
  space: ok
  view: ok
  play: ok
PRESET CHECK faults=3
```
