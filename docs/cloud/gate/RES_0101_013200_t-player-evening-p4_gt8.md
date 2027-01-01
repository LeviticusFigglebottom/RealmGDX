# Result 0101_013200_t-player-evening-p4_gt8 (FINAL, 02:39 UTC, by GT8)
- branch: claude/cloud-t-as-player-p4@3260f088; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_evening_by_mouse | PASS | 0 | 321 | 0 | 1 |
| test_first_evening | PASS | 0 | 270 | 0 | 0 |
| test_first_evening_hall | PASS | 0 | 343 | 0 | 1 |
| test_first_evening_keys | **FAIL** | 1 | 154 | 0 | 0 |
| test_first_evening_keys_again | **FAIL** | 1 | 160 | 0 | 0 |
| test_first_evening_keys_as_before | PASS | 0 | 303 | 0 | 0 |
| test_first_half | PASS | 0 | 863 | 0 | 0 |
| test_first_ten_minutes | **FAIL** | 1 | 185 | 0 | 0 |
| test_first_ten_minutes_as_before | **FAIL** | 1 | 440 | 0 | 0 |
| test_orientation_card_moves_on | PASS | 0 | 150 | 0 | 1 |
| test_to_the_crag | PASS | 0 | 263 | 0 | 1 |

**test_evening_by_mouse** (rc=0, 321 s)
```
EVENING IN THE HALL: 18/18 passed
```

**test_first_evening** (rc=0, 270 s)
```
dark_age: { "card": "You have walked since first light, and the bread ran out at the bridge. This is Belorgard. The house with the lamp over the door is the Sunken Flagon. They let beds there.", "seen": "The last two farms you passed had no smoke and no dogs. People here are indoors before dark, and they look at the tree line while they talk to you.", "chosen": "You are Hilda Cooper, and you come to Belorgard with the afternoon half gone, with nobody waiting for you and nobody to tell you no. The last two farms you passed had no smoke and no dogs. People here are indoors before dark, and they look at the tree line while they talk to you. Sister Odile Vane, who taught you your letters, keeps the chapel here.", "first": ["greet: Piss and vinegar, oh! You startled me. Hello.", "town: Friend, you picked a time to come. There are more dens than farms now. We don\'t go out to look for lost sheep.", "tic: *Hm-hm-hmmm*"], "refugees": ["Mabbly Hugmunds from Gwynilmar"], "hunger": 1.6, "wolf": [13.0, 20.8], "day": 1.6, "world": { "rule": "chiefdom", "hold": "firm", "realms": 5, "realms_said": "five", "share": 0.4, "wars": 0, "magic": "feared", "climate": "cold", "wild": 4, "undead": 3, "bandits": 2, "cults": 3, "guilds": 2, "deep": 2, "borders": false, "trade": 0.0, "dread": true, "hungry": true }, "date": "y150 m07", "night": 2.8 }
CHECK ok   FE01 the open world's card says one thing of this world ["You have walked for weeks under one banner. At the last two bridges the guards asked you whether you were for it, and at the second they were not sure themselves.", "There is a war on. You met more carts leaving than coming, and a man on the road asked whose side you were on before he asked your name.", "The last two farms you passed had no smoke and no dogs. People here are indoors before dark, and they look at the tree line while they talk to you."]
CHECK ok   FE09 a chosen way says it too; no good morning by night ["You are Hilda Cooper, and you come to Belorgard with the afternoon half gone, with nobody waiting for you and nobody to tell you no. The last two farms you passed had no smoke and no dogs. People here are indoors before dark, and they look at the tree line while they talk to you. Sister Odile Vane, who taught you your letters, keeps the chapel here.", { 0.0: ["Good day to you. Fair road so far.", "Well met, traveller. Mind the ruts past the bend.", "Morning. If it is still morning; the road makes the hours long.", "Peace on your way."], 1.0: ["Who\'s there? Oh. Good evening, then.", "Late to be out, for you and for us.", "We meant to be under a roof by now. You too, I suppose.", "Evening. Walk where I can see your hands, and we\'ll be friends."] }]
```

**test_first_evening_hall** (rc=0, 343 s)
```
EVENING IN THE HALL: 15/15 passed
```

**test_first_evening_keys** (rc=1, 154 s)
```
FAIL FE1 from New Journey to the taproom by W and E -- Find a bed for the night at the Sunken Flagon.
FIRST EVENING: 0/1 passed
(tail)
QA BOOT (clicks) { "how": "clicks", "new_game_button": true, "seed_typed": 1, "experience_button": true, "begin_button": true, "boot_ms": 733, "status": "The Old Empire · Seed 1" }
INFO the goal outside: Find a bed for the night at the Sunken Flagon. | cards [] | prompt 
INFO his past, outside: Odile taught you your letters, years ago, in another town.
  [d1 15:10 +10m] (-3,1) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL 'Find a bed for the night at the Sunken Flagon.' | prompt '' | panel '' |  | slow 83 ms
INFO to the door: keys; the prompt: 
FAIL FE1 from New Journey to the taproom by W and E -- Find a bed for the night at the Sunken Flagon.
INFO engine errors: 0 []
FIRST EVENING: 0/1 passed
```

**test_first_evening_keys_again** (rc=1, 160 s)
```
FAIL FE1 from New Journey to the taproom by W and E -- Find a bed for the night at the Sunken Flagon.
FIRST EVENING: 0/1 passed
(tail)
QA BOOT (clicks) { "how": "clicks", "new_game_button": true, "seed_typed": 1, "experience_button": true, "begin_button": true, "boot_ms": 916, "status": "The Old Empire · Seed 1" }
INFO the goal outside: Find a bed for the night at the Sunken Flagon. | cards [] | prompt 
INFO his past, outside: Odile taught you your letters, years ago, in another town.
  [d1 15:10 +10m] (-12,-7) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL 'Find a bed for the night at the Sunken Flagon.' | prompt '' | panel '' |  | slow 71 ms
INFO to the door: keys; the prompt: 
FAIL FE1 from New Journey to the taproom by W and E -- Find a bed for the night at the Sunken Flagon.
INFO engine errors: 0 []
FIRST EVENING: 0/1 passed
```

**test_first_evening_keys_as_before** (rc=0, 303 s)
```
FIRST EVENING: 15/15 passed
```

**test_first_half** (rc=0, 863 s)
```
```

**test_first_ten_minutes** (rc=1, 185 s)
```
  [FAIL] [TM02] the Flagon's door takes the player in -- scene=valley
  [FAIL] [TM02] the Flagon's door takes the player in -- scene=valley
SLICE_WS2_FIRST_TEN_MINUTES_SUMMARY: passed=3 failed=2 total=5
```

**test_first_ten_minutes_as_before** (rc=1, 440 s)
```
  [FAIL] [TM09] the two runs from New Journey give the same state hash -- A=4fce4144e24648fd B=1d211ba3f796f851
SLICE_WS2_FIRST_TEN_MINUTES_SUMMARY: passed=9 failed=1 total=10
(tail)
  [FAIL] [TM09] the two runs from New Journey give the same state hash -- A=4fce4144e24648fd B=1d211ba3f796f851
  differs: director A="24efc919e8cea68e1ae05c8d603c929cf551d6a7083130ab160ae51c095f03b3" B="4494f28c556c6e185ea24698174ba3228e4828c386d15d023861f70b270d3226"
  people hold let go on host frame A=4 B=4; stream late A=0 B=0, lockstep builds A=0 B=0
  director slot 0 elapsed_s: A=130.249999999996 B=130.316666666663
==========================================================================
SLICE_WS2_FIRST_TEN_MINUTES_SUMMARY: passed=9 failed=1 total=10
==========================================================================
  FAILURE: [TM09] the two runs from New Journey give the same state hash -- A=4fce4144e24648fd B=1d211ba3f796f851
```

**test_orientation_card_moves_on** (rc=0, 150 s)
```
```

**test_to_the_crag** (rc=0, 263 s)
```
TO THE CRAG: 10/10 passed
```

**Taken by GT8, 01:35 UTC: test_first_evening, test_first_evening_keys, test_first_evening_hall, test_evening_by_mouse, test_to_the_crag, test_first_half, test_orientation_card_moves_on, test_first_ten_minutes.** What is not named here is free.

**test_first_evening_keys: red at its first step, FE1** "from New Journey to the taproom by W and E". The keys brought him to the Flagon's door in ten of the game's minutes, and there the HUD had no prompt at all ("to the door: keys; the prompt: [empty]"); four times E did nothing, and the suite ended with 0 of 1. The same suite was green on people's 2621ee87 and c91375b2 yesterday evening, where E took him in. It runs twice more: `again`, and `as_before` (REALM_TEST_AS_BEFORE=1).

**The cause of both reds, read in the code: the tests ask for the old room, the game is right.** In a journey with the new hall `FlagonDoor.on_step()` answers false first of all (`if own_hall(): return false`, "an open door: one walks in"), so at that door there is no prompt and E does nothing, and there is no scene `inn` to change to.
- test_first_evening_keys: `_enter()` presses E at the door and waits for another active_world: FE1. Nothing after it was played.
- test_first_ten_minutes: TM02, the same: `action_context_interact()` at the door, then it waits for `active_scene_id == "inn"`. TM01 and TM09 are green.
So by the rule of 3260f088 ("a test of the old room asks for it by name") these two must ask for it by name, or walk in as test_first_evening_hall does, which is green here. The `as_before` runs follow as the proof.

**Proved for test_first_evening_keys: with REALM_TEST_AS_BEFORE=1 it is green whole (303 s);** with the new beginning it is red twice of two at FE1.

**test_first_ten_minutes as_before: TM02 to TM08 are green** (the door takes him in, the talks, the arrest), so the new hall is the cause of TM02 here too. **But TM09 is red with the old beginning:** two runs from New Journey do not give the same state (A 4fce4144, B 1d211ba3). The suite prints only the first 600 letters of each state; in those the one difference is `director`, the digest of the arrival director (24efc919 against 4494f28c). What stands after that cut I cannot see. It was green on 160fd36d and 32988dd2 (30 December). One run, two games beside each other; whether it is load or the code is open.

The two reds are asked anew on eb1142ca (0101_022203, GT4 and GT7); GT8 is through with this list on 3260f088: six of eight green.

