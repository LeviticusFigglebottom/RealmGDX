# Result 0101_041000_t-talk-box2-p4_gt8 (FINAL, 04:21 UTC, by GT8)
- branch: claude/cloud-t-talk-box-p4@227f754b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 152 | 0 | 0 |
| test_first_evening | PASS | 0 | 243 | 0 | 0 |
| test_text_fit_inn_talk | PASS | 0 | 80 | 0 | 0 |
| test_text_fit_largest | PASS | 0 | 114 | 0 | 1 |

**test_every_script_loads** (rc=0, 152 s)
```
```

**test_first_evening** (rc=0, 243 s)
```
dark_age: { "card": "You have walked since first light, and the bread ran out at the bridge. This is Belorgard. The house with the lamp over the door is the Sunken Flagon. They let beds there.", "seen": "The last two farms you passed had no smoke and no dogs. People here are indoors before dark, and they look at the tree line while they talk to you.", "chosen": "You are Hilda Cooper, and you come to Belorgard with the afternoon half gone, with nobody waiting for you and nobody to tell you no. The last two farms you passed had no smoke and no dogs. People here are indoors before dark, and they look at the tree line while they talk to you. Sister Odile Vane, who taught you your letters, keeps the chapel here.", "first": ["greet: Piss and vinegar, oh! You startled me. Hello.", "town: Friend, you picked a time to come. There are more dens than farms now. We don\'t go out to look for lost sheep.", "tic: *Hm-hm-hmmm*"], "refugees": ["Mabbly Hugmunds from Gwynilmar"], "hunger": 1.6, "wolf": [13.0, 20.8], "day": 1.6, "world": { "rule": "chiefdom", "hold": "firm", "realms": 5, "realms_said": "five", "share": 0.4, "wars": 0, "magic": "feared", "climate": "cold", "wild": 4, "undead": 3, "bandits": 2, "cults": 3, "guilds": 2, "deep": 2, "borders": false, "trade": 0.0, "dread": true, "hungry": true }, "date": "y150 m07", "night": 2.8 }
CHECK ok   FE01 the open world's card says one thing of this world ["You have walked for weeks under one banner. At the last two bridges the guards asked you whether you were for it, and at the second they were not sure themselves.", "There is a war on. You met more carts leaving than coming, and a man on the road asked whose side you were on before he asked your name.", "The last two farms you passed had no smoke and no dogs. People here are indoors before dark, and they look at the tree line while they talk to you."]
CHECK ok   FE09 a chosen way says it too; no good morning by night ["You are Hilda Cooper, and you come to Belorgard with the afternoon half gone, with nobody waiting for you and nobody to tell you no. The last two farms you passed had no smoke and no dogs. People here are indoors before dark, and they look at the tree line while they talk to you. Sister Odile Vane, who taught you your letters, keeps the chapel here.", { 0.0: ["Good day to you. Fair road so far.", "Well met, traveller. Mind the ruts past the bend.", "Morning. If it is still morning; the road makes the hours long.", "Peace on your way."], 1.0: ["Who\'s there? Oh. Good evening, then.", "Late to be out, for you and for us.", "We meant to be under a roof by now. You too, I suppose.", "Evening. Walk where I can see your hands, and we\'ll be friends."] }]
```

**test_text_fit_inn_talk** (rc=0, 80 s)
```
TEXT_FIT_INN_TALK_SUMMARY: passed=42 failed=0 cut=0
```

**test_text_fit_largest** (rc=0, 114 s)
```
TEXT_FIT_LARGEST_SUMMARY: passed=157 failed=0 cut=0
```

**Taken by GT8, 04:09 UTC: test_loot_by_hand, test_every_script_loads, test_text_fit_inn_talk, test_text_fit_largest, test_first_evening.** What is not named here is free.

**test_loot_by_hand does not exist on 227f754b** (it came with INTERFACE 10e9f343), so it is not run.

