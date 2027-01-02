# Result 0101_044939_interface-heard3-p4_gt8 (FINAL, 05:55 UTC, by GT8)
- branch: claude/prod-interface-p4@b322380b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_at_ease | PASS | 0 | 267 | 0 | 0 |
| test_camp_days_e2e | **FAIL** | 1 | 533 | 0 | 0 |
| test_camp_days_e2e_probe | **FAIL** | 1 | 517 | 0 | 0 |
| test_dg_works_e2e | **FAIL** | 1 | 214 | 0 | 3 |
| test_every_script_loads | PASS | 0 | 134 | 0 | 0 |
| test_first_evening | PASS | 0 | 219 | 0 | 0 |
| test_keys_photo | **FAIL** | 1 | 157 | 0 | 0 |
| test_known_land_journey | **FAIL** | 1 | 124 | 1 | 0 |
| test_known_land_journey_probe | **FAIL** | 1 | 120 | 1 | 0 |
| test_n_angling_e2e | PASS | 0 | 274 | 0 | 1 |
| test_n_siege_look_e2e | PASS | 0 | 137 | 0 | 0 |
| test_n_wading_e2e | **FAIL** | 1 | 101 | 0 | 0 |
| test_old_deeds_live | **FAIL** | 1 | 140 | 0 | 0 |
| test_pack_dungeon_e2e | **FAIL** | 1 | 120 | 180 | 0 |
| test_pad_pages_probe | PASS | 0 | 128 | 0 | 1 |
| test_playable_wave5_integrated | PASS | 0 | 187 | 0 | 3 |
| test_town_election_day | **FAIL** | 1 | 197 | 0 | 1 |
| test_trade_window | PASS | 0 | 51 | 0 | 0 |
| test_valley_polish | **FAIL** | 1 | 215 | 0 | 9 |
| test_valley_polish_probe | **FAIL** | 1 | 236 | 0 | 10 |
| test_w_fix_luxury_live | PASS | 0 | 859 | 0 | 0 |
| test_w_fix_luxury_live_probe | PASS | 0 | 875 | 0 | 0 |
| test_w_fix_ruler_live | PASS | 0 | 384 | 0 | 0 |
| test_we_places_journey | **FAIL** | 1 | 351 | 0 | 1 |
| test_we_sickness_journey | **FAIL** | 1 | 395 | 0 | 1 |
| test_we_sickness_journey_probe | PASS | 0 | 375 | 0 | 1 |
| test_we_sight_journey | **FAIL** | 1 | 185 | 0 | 2 |
| test_wild_evenings_journey_probe | PASS | 0 | 602 | 0 | 1 |

**test_at_ease** (rc=0, 267 s)
```
```

**test_camp_days_e2e** (rc=1, 533 s)
```
CHECK FAIL W6: out to the Title and in by Continue: the same life [{ "goods": "[{ \"id\": \"smoked_meat\", \"name\": \"smoked meat\", \"qty\": 1.0 }, { \"id\": \"flint\", \"name\": \"knapped flint cores\", \"qty\": 6.0 }, { \"id\": \"obsidian\", \"name\": \"obsidian blades & spears\", \"qty\": 2.0 }, { \"id\": \"mammoth_hide\", \"name\": \"cured mammoth hide\", \"qty\": 2.0 }]", "flags": ["arrived", "done:bare_racks", "done:raise_roof", "done:roof_down", "done:winter_pit", "end:ask_ketu", "end:feed", "end:own_hides", "end:raise_in", "fed_outcasts", "fourth_day", "gathered:bone_poles", "gathered:river_fish", "hung_own", "ketu_shared", "met:birch_stand", "met:bone_lodge", "met:fish_weir", "met:ketu_tent", "met:long_hearth", "met:outcast_fire", "met:pit_dwelling", "met:racks_bare", "met:winter_stones", "outcasts_home", "racks_filled", "roof_mine", "slept", "taken:bare_racks", "taken:raise_roof", "taken:roof_down", "taken:winter_pit", "third_day"], "store": 5, "day": 4, "morning": 36200, "done": 4 }, {  }]
TEST camp_days_e2e FAIL (48 checks, 1 failed)
(tail)
       [3] take_for_save (res://core/game_session.gd:916)
       [4] save_to_file (res://core/game_session.gd:901)
       [5] save_valley (res://scenes/valley/valley_session.gd:3347)
       [6] action_quick_save (res://scenes/valley/living_valley.gd:4464)
       [7] action_quick_save_behind (res://scenes/valley/living_valley.gd:4486)
       [8] _unhandled_input (res://scenes/valley/living_valley.gd:4743)
CHECK FAIL W6: out to the Title and in by Continue: the same life [{ "goods": "[{ \"id\": \"smoked_meat\", \"name\": \"smoked meat\", \"qty\": 1.0 }, { \"id\": \"flint\", \"name\": \"knapped flint cores\", \"qty\": 6.0 }, { \"id\": \"obsidian\", \"name\": \"obsidian blades & spears\", \"qty\": 2.0 }
TEST camp_days_e2e FAIL (48 checks, 1 failed)
```

**test_camp_days_e2e_probe** (rc=1, 517 s)
```
CHECK FAIL W6: out to the Title and in by Continue: the same life [{ "goods": "[{ \"id\": \"smoked_meat\", \"name\": \"smoked meat\", \"qty\": 1.0 }, { \"id\": \"flint\", \"name\": \"knapped flint cores\", \"qty\": 6.0 }, { \"id\": \"obsidian\", \"name\": \"obsidian blades & spears\", \"qty\": 2.0 }, { \"id\": \"mammoth_hide\", \"name\": \"cured mammoth hide\", \"qty\": 2.0 }]", "flags": ["arrived", "done:bare_racks", "done:raise_roof", "done:roof_down", "done:winter_pit", "end:ask_ketu", "end:feed", "end:own_hides", "end:raise_in", "fed_outcasts", "fourth_day", "gathered:bone_poles", "gathered:river_fish", "hung_own", "ketu_shared", "met:birch_stand", "met:bone_lodge", "met:fish_weir", "met:ketu_tent", "met:long_hearth", "met:outcast_fire", "met:pit_dwelling", "met:racks_bare", "met:winter_stones", "outcasts_home", "racks_filled", "roof_mine", "slept", "taken:bare_racks", "taken:raise_roof", "taken:roof_down", "taken:winter_pit", "third_day"], "store": 5, "day": 4, "morning": 36200, "done": 4 }, {  }]
TEST camp_days_e2e FAIL (48 checks, 1 failed)
(tail)
GT8 out true world LivingValley:<Node3D#1814338478996> menu MainMenu:<Control#1437220211594>
GT8 button SaveAndLeaveButton 'Save and leave' disabled false
GT8 button LeaveButton 'Leave' disabled false
GT8 button StayButton 'Stay' disabled false
    . no arrow path from SaveAndLeaveButton to ContinueButton
GT8 back false world LivingValley:<Node3D#1814338478996>
CHECK FAIL W6: out to the Title and in by Continue: the same life [{ "goods": "[{ \"id\": \"smoked_meat\", \"name\": \"smoked meat\", \"qty\": 1.0 }, { \"id\": \"flint\", \"name\": \"knapped flint cores\", \"qty\": 6.0 }, { \"id\": \"obsidian\", \"name\": \"obsidian blades & spears\", \"qty\": 2.0 }
TEST camp_days_e2e FAIL (48 checks, 1 failed)
```

**test_dg_works_e2e** (rc=1, 214 s)
```
  [FAIL] SET :: eight bays set by click and by key lock into one frame, paid from the pack (holds false, with the fault false) -- 19 goods for 7 pieces, phase (2, 2)
  [FAIL] HOUSE :: walls and a door without a roof are not yet a house (holds true, with the fault true)
  [FAIL] HOUSE :: with four spans of roof it is a house, by its shape (holds false, with the fault false) -- <null>; 'You set the roof.'
  [FAIL] SET :: a hearth and a bed go in, one to a square (holds false, with the fault false) -- You have built there already.
  [FAIL] DOOR :: and in again over the sill (holds true, with the fault true) -- -1.36 m
  [FAIL] FIRE :: the hearth warms who sits by it, and it is among the world's fires (holds false, with the fault false)
  [FAIL] FIRE :: a meal is cooked on it from the pack (holds false, with the fault false) -- You have built there already.; card false, meat 1 -> 1, 0 minutes
  [FAIL] BED :: by night he sleeps in his own bed under his own roof and wakes in the morning; not by day, not under the open sky (holds false, with the fault false) -- rests 0 -> 0, 'The bed stands under the open sky. Close it in with walls, a door and a roof, and you can sleep in it.', without its roof 'The bed stands under the open sky. Close it in with walls, a door and a roof, and you can sleep in it.'
  [FAIL] FENCE :: a run of fence stands by itself in the yard (holds false, with the fault true)
  [FAIL] DOWN :: the shove key takes down the wall he looks at for half its timber, and the house is open (holds true, with the fault true) -- 'You set the wall.'
  [FAIL] SAVE :: after save, title and Continue it stands as it stood: every piece, solid, drawn, a house (holds false, with the fault false) -- 12 pieces, 9 bodies, 1 looks, he woke 0.0 m off
DG_WORKS_E2E_SUMMARY: passed=27 failed=11 total=38
```

**test_every_script_loads** (rc=0, 134 s)
```
```

**test_first_evening** (rc=0, 219 s)
```
dark_age: { "card": "You have walked since first light, and the bread ran out at the bridge. This is Belorgard. The house with the lamp over the door is the Sunken Flagon. They let beds there.", "seen": "The last two farms you passed had no smoke and no dogs. People here are indoors before dark, and they look at the tree line while they talk to you.", "chosen": "You are Hilda Cooper, and you come to Belorgard with the afternoon half gone, with nobody waiting for you and nobody to tell you no. The last two farms you passed had no smoke and no dogs. People here are indoors before dark, and they look at the tree line while they talk to you. Sister Odile Vane, who taught you your letters, keeps the chapel here.", "first": ["greet: Piss and vinegar, oh! You startled me. Hello.", "town: Friend, you picked a time to come. There are more dens than farms now. We don\'t go out to look for lost sheep.", "tic: *Hm-hm-hmmm*"], "refugees": ["Mabbly Hugmunds from Gwynilmar"], "hunger": 1.6, "wolf": [13.0, 20.8], "day": 1.6, "world": { "rule": "chiefdom", "hold": "firm", "realms": 5, "realms_said": "five", "share": 0.4, "wars": 0, "magic": "feared", "climate": "cold", "wild": 4, "undead": 3, "bandits": 2, "cults": 3, "guilds": 2, "deep": 2, "borders": false, "trade": 0.0, "dread": true, "hungry": true }, "date": "y150 m07", "night": 2.8 }
CHECK ok   FE01 the open world's card says one thing of this world ["You have walked for weeks under one banner. At the last two bridges the guards asked you whether you were for it, and at the second they were not sure themselves.", "There is a war on. You met more carts leaving than coming, and a man on the road asked whose side you were on before he asked your name.", "The last two farms you passed had no smoke and no dogs. People here are indoors before dark, and they look at the tree line while they talk to you."]
CHECK ok   FE09 a chosen way says it too; no good morning by night ["You are Hilda Cooper, and you come to Belorgard with the afternoon half gone, with nobody waiting for you and nobody to tell you no. The last two farms you passed had no smoke and no dogs. People here are indoors before dark, and they look at the tree line while they talk to you. Sister Odile Vane, who taught you your letters, keeps the chapel here.", { 0.0: ["Good day to you. Fair road so far.", "Well met, traveller. Mind the ruts past the bend.", "Morning. If it is still morning; the road makes the hours long.", "Peace on your way."], 1.0: ["Who\'s there? Oh. Good evening, then.", "Late to be out, for you and for us.", "We meant to be under a roof by now. You too, I suppose.", "Evening. Walk where I can see your hands, and we\'ll be friends."] }]
```

**test_keys_photo** (rc=1, 157 s)
```
  [FAIL] PH2 :: station: it frees the mouse, and then gives it back -- ["activity"], then []
  [FAIL] PH2 :: tales_gear: it frees the mouse, and then gives it back -- ["tales"], then []
=== test_keys_come_back, flagon, alone 1 of 2: 11 passed, 2 failed ===
```

**test_known_land_journey** (rc=1, 124 s)
```
SCRIPT ERROR: Invalid access to property or key 'atlas_view' on a base object of type 'Nil'.
FAIL KJ1a the map key opens the atlas on the valley's sheet
KNOWN LAND JOURNEY: 0/1 passed
```

**test_known_land_journey_probe** (rc=1, 120 s)
```
SCRIPT ERROR: Invalid access to property or key 'atlas_view' on a base object of type 'Nil'.
FAIL KJ1a the map key opens the atlas on the valley's sheet
KNOWN LAND JOURNEY: 0/1 passed
```

**test_n_angling_e2e** (rc=0, 274 s)
```
test_n_angling_e2e: 8 passed, 0 failed
```

**test_n_siege_look_e2e** (rc=0, 137 s)
```
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
== 24 passed, 0 failed ==
SUMMARY 24/24
```

**test_n_wading_e2e** (rc=1, 101 s)
```
  [FAIL] WD04 :: planted: with the old rule the boat has no words -- [@interact] Board your boat
test_n_wading_e2e: 5 passed, 1 failed
(tail)
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
  [PASS] WD01 :: alone in the pond the drink is offered and E drinks -- in water true, HUD '[@interact] Drink from the river (the water is not clean)', tick 52123140
  [PASS] WD02 :: the sword laid down in the water: 'Take up', and E takes it -- drop true, HUD '[@interact] Take up steel arming sword', hand <RefCounted#-9223370375373512190>
  [PASS] WD04 :: planted: with the old rule the drink takes the sword's words -- [@interact] Drink from the river (the water is not clean)
  [PASS] WD03 :: in the water by his skiff: her words, and E boards her -- wet true, HUD '[@interact] Board your boat', aboard true
  [FAIL] WD04 :: planted: with the old rule the boat has no words -- [@interact] Board your boat
  [PASS] WD05 :: 0 script errors
test_n_wading_e2e: 5 passed, 1 failed
```

**test_old_deeds_live** (rc=1, 140 s)
```
CHECK FAIL A WORD: residents tell of it, nine years on []
CHECK FAIL the same marks after a save and load ["[@interact] Hilde\'s Granary", []]
TEST old_deeds_live FAIL (17 checks, 2 failed)
```

**test_pack_dungeon_e2e** (rc=1, 120 s)
```
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'tier' on a base object of type 'Dictionary'.
  [FAIL] PD2 with it an abandoned mine may be one: [""]
  [FAIL] DK1 the region places a site of a kind looked for (-, -, slot -1)
SUMMARY: 3/5 PASS, 2 FAIL
```

**test_pad_pages_probe** (rc=0, 128 s)
```
```

**test_playable_wave5_integrated** (rc=0, 187 s)
```
  [PASS] W5-25 All 14 Craftworks & Arts pillar subsystems execute live via `pillar <id>` with valid state_hash — passed=14/14 failed=[]
  [PASS] W5-26 First 11 Civic & Livelihoods pillar subsystems execute live via `pillar <id>` — passed=11/11 failed=[]
  [PASS] W5-27 Remaining 11 Civic & Livelihoods pillar subsystems execute live via `pillar <id>` — passed=11/11 failed=[]
  [PASS] W5-28 All 12 Wayfaring, Seas & Spectacle pillar subsystems execute live via `pillar <id>` — passed=12/12 failed=[]
  [PASS] W5-29 All 18 Wave 3/4 Institutions & Living-World subsystems execute live via `pillar <id>` — passed=18/18 failed=[]
=== Wave 5 Summary: 36 passed, 0 failed (orphan_delta=0, codex=945, subsystems=79) ===
```

**test_town_election_day** (rc=1, 197 s)
```
FAIL ED1p planted: at 18.6 h of the eve nobody speaks of it yet
FAIL ED2 the evening before (18.7 h, after 15 nights) the inn's card and the board name them
FAIL ED3 at 18.7 h nothing yet, at 18.7 h a table and two candidates, and the seven who vote on the square  [[], crowd 0]
TOWN ELECTION DAY: 2/5 passed
```

**test_trade_window** (rc=0, 51 s)
```
```

**test_valley_polish** (rc=1, 215 s)
```
  [FAIL] AUDIO :: cove_swim_splash_submerge_dip_and_surface_clear — dip_under=false dip_surf=false cats=[&"water_enter", &"swim_stroke"]
  [FAIL] AUTOSAVE :: manual_quicksave_and_quickload_alongside_autosaves — file=quick.rlmsav sid 216172782113783820->216172782113783831->216172782113783809
VALLEY_POLISH_SUITE FAIL passed=19 failed=2 total=21
```

**test_valley_polish_probe** (rc=1, 236 s)
```
  [FAIL] AUDIO :: cove_swim_splash_submerge_dip_and_surface_clear — dip_under=false dip_surf=false cats=[&"water_enter", &"swim_stroke"]
  [FAIL] AUTOSAVE :: manual_quicksave_and_quickload_alongside_autosaves — file=quick.rlmsav sid 216172782113783820->216172782113783831->216172782113783809
VALLEY_POLISH_SUITE FAIL passed=19 failed=2 total=21
```

**test_w_fix_luxury_live** (rc=0, 859 s)
```
W FIX LUXURY: 10 passed, 0 failed
```

**test_w_fix_luxury_live_probe** (rc=0, 875 s)
```
W FIX LUXURY: 4 passed, 0 failed
```

**test_w_fix_ruler_live** (rc=0, 384 s)
```
W_FIX_RULER_SUMMARY: passed=20 failed=0 total=20
```

**test_we_places_journey** (rc=1, 351 s)
```
    TOAST [d12 12:00] Belorgard's fever has passed. Those who had it are up and about again.
FAIL WJ3 from autumn into winter: ice hangs from the mill  [60 days on: { "live": true, "acts": true, "snow": 0, "frost": false, "wet": 0, "flood": 0, "dry": false, "thaw": false, "storm": false, "state": "clear", "falls": "", "air_c": 22, "season": "spring" }; it was { "live": true, "acts": true, "snow": 0, "frost": false, "wet": 0, "flood": 0, "dry": false, "thaw": false, "storm": false, "state": "clear", "falls": "", "air_c": 20, "season": "autumn" }]
FAIL WJ3 and the card says so  [: The windmill | [Leave] | A post-mill on a rise, sails turning with the wind. The miller is dusted white a | Who is here | the miller, cursing the wind | Your purse | 136 | [1. Lend a hand for a few hours (6 copper] | Day work, once a day. | [2. Buy a sack of flour (4 coppers)] | Into your pack. | [3. Ask for news] | Working people hear everything. And maybe a place you have not found. | [4. Dress ]
FAIL WJ4 F9 over the change of season: the autumn's mill, voxel for voxel
PASS WJ7 no SCRIPT ERROR; never through the floor  [0 []]
WE PLACES JOURNEY: 11/14 passed
```

**test_we_sickness_journey** (rc=1, 395 s)
```
FAIL SJ4 they step back and say so  [[1, []]]
FAIL SJ5 after F9 he is as sick as he was  [["symptomatic", ""]]
FAIL SJ5 the same people sick, and no second telling  [[{ "baker": 2002, "dain_copper": 2004, "wendel_marsh": 2003 }, { "baker": 2002, "dain_copper": 2004, "wendel_marsh": 2003 }, { "216172782113783844": 2000 }]]
FAIL SJ6 the healer's draught cures him, at the price of the days  [0 paid, 10 on a plain day, card []]
WE SICKNESS JOURNEY: 26/30 passed
```

**test_we_sickness_journey_probe** (rc=0, 375 s)
```
WE SICKNESS JOURNEY: 30/30 passed
```

**test_we_sight_journey** (rc=1, 185 s)
```
  FAIL J4 asked about the weather, he says what truly comes  [clear -> { "state": "overcast", "in_hours": 4.0 }: Your coin's as round as anyone's, but it draws the watch. Be quick. New boots, or new here? The soldiers pass through twice a year, and each time they ask the way, stranger.]
(tail)
  ok   J6 a lantern lit by its key shows him to all  [0.62 -> 1.00]
  ok   J6 put out, the dark hides him again  [0.62]
  ok   J8 clear when he lay down, storm when he rose: they have long taken it in  [idling 0, children 0]
  ok   J8 storm when he lay down, clear when he rose: they have long taken it in  [idling 7, children 2]
  ok   J7 no script errors, no orphans  [[] orphans 0 of 0]
test_we_sight_journey: 16/17
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_wild_evenings_journey_probe** (rc=0, 602 s)
```
    TOAST [d1 19:19] You walk with them a mile. Their leader says: They passed two farms with no smoke and no dogs. They did not stop to ask.
  LATER ["You walk with them a mile. Their leader says: They steered by a lit window that had been dark all week, and one of them wept to see it.", "You walk with them a mile. Their leader says: They passed two farms with no smoke and no dogs. They did not stop to ask."]
PASS EJ5 dark_age: the next people met tell of 'evening_ember', once, also over F5 and F9  [["You walk with them a mile. Their leader says: They steered by a lit window that had been d", "You walk with them a mile. Their leader says: They passed two farms with no smoke and no d"]]
PASS EJ6 dark_age: no SCRIPT ERROR  [[]]
test_wild_evenings_journey (dark_age, seed 11): 10/10 passed
```

**Taken by GT8, 04:53 UTC: test_every_script_loads, test_trade_window.** What is not named here is free.

