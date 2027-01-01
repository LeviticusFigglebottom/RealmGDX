# Result 0101_032501_t-player5-lives-p4_gt8 (FINAL, 03:58 UTC, by GT8)
- branch: claude/cloud-t-as-player-p4@7250ded8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_fix_companions | **FAIL** | 1 | 277 | 0 | 2 |
| test_fix_crime | PASS | 0 | 327 | 0 | 1 |
| test_fix_forge | PASS | 0 | 201 | 0 | 1 |
| test_fix_lessons | PASS | 0 | 263 | 0 | 1 |
| test_life_factions | PASS | 0 | 1400 | 0 | 2 |
| test_life_lines | **FAIL** | 1 | 171 | 0 | 0 |
| test_life_lines_as_before | PASS | 0 | 181 | 0 | 0 |
| test_life_skills | PASS | 0 | 213 | 0 | 2 |

**test_fix_companions** (rc=1, 277 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Halafell" at (160, -680): fish, strand round well_square, 29 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS FC0 New Journey: six companions wait in town, the party is empty  [purse=130 minute=901]
  first-timer at comp_alden: prompt '[@interact] Ask Ser Alden of Oakhaven to join you' first 'leave' join shut (Alden waits to hear of a good deed of yours: a crag bandit brought down, a gift, a rescue, mercy shown.) -> no
  first-timer at comp_bram: prompt '[@interact] Ask Bram Ironheel to join you' first 'leave' join shut (Bram wants to see you take a lesson at the drill ring first.) -> no
  first-timer at comp_hilda: prompt '[@interact] Ask Hilda Brennick to join you' first 'leave' join shut (Hilda Brennick wants 300 copper up front. Your purse holds 130.) -> no
  first-timer at comp_maren: prompt '[@interact] Ask Sister Maren to join you' first 'join' join open () -> JOINED
  first-timer at comp_torin: prompt '[@interact] Ask Torin Fairley to join you' first 'leave' join shut (Torin Fairley says the realm does not speak well enough of you yet (standing 0, they want 25).) -> no
  first-timer at comp_vespera: prompt '[@interact] Ask Vespera the Cutpurse to join you' first 'hear' join shut (Vespera has not taken your measure yet: hear her out.) -> no
PASS FC1 the first-timer's E and first button take on only Maren; every other card shuts join, not first, with its reason  [joined=["comp_maren"] bad=[] purse 130->130]
PASS FC2 planted faults: Torin's terms wiped makes a second free join (caught); the Ledger's door is refused  [torin_free_join=true ledger=ask_in_person]
PASS FC3 before any deed, Talk on a companion's card is shut with a reason and nothing is said  [hint: Sister Maren has seen nothing of how you go about things yet. Do something, and they will have words for it.]
PASS FC4 a lesson at the drill ring earns Bram: his join is open and first, and he joins  [first=join party=["comp_bram", "comp_maren"]]
PASS FC5 Vespera's talk: the wrong answer keeps her shut, the right one opens join; she joins  [hear_first=true shut_after_wrong=true open_after_right=true]
PASS FC6 Hilda's 300: shut while the purse is short; paid by her join button, she joins  [hint='Hilda Brennick wants 300 copper up front. Your purse holds 70.' paid=300]
PASS FC7 a good deed earns Alden and he is named; the party cap of 4 keeps him waiting  [told=Word of what you did reaches Ser Alden of Oakhaven. He would ride with you now, if you ask him. hint=Ser Alden of Oakhaven shakes their head. 'You already lead 4. There's no room for me.']
PASS FC8 a night at the Flagon: nobody leaves the party or the war band  [the words came: true, words after the press '[@interact] Ask for a bed for the night', the inn's card open: true, slept 840 min, party ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"], band ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"]]
  (comp_bram said nothing: button {  }, spoken [])
  (comp_hilda said nothing: button {  }, spoken [])
  (comp_maren said nothing: button {  }, spoken [])
  (E would use comp:card:comp_maren near comp_vespera)
  (met {  }; he (21.1, 3.2, -10.5), comp_vespera nobody; E could take: rehost:smithy 26.5/2.6, rehost:campfire 127.1/2.6, rehost:quarry 137.8/2.6, rehost:prop:sparring_ring 44.8/2.6, rehost:prop:guild_strongbox 15.2/2.6, rehost:prop:war_council_table 54.2/2.6, rehost:prop:hunters_trailhead 98.2/2.6, rehost:prop:herbalist_glade 135.5/2.6, rehost:prop:hunters_blind 195.5/2.6, rehost:prop:road_patrol 37.0/2.6, rehost:prop:wandering_minstrel 60.6/2.6, rehost:waystone:grand_guild_post 19.1/2.6, rehost:waystone:civic_cathedral_board 134.6/2.6, rehost:waystone:admiralty_wayfarer_post 75.6/2.6, rehost:waystone:assize_exchequer_pillar 16.4/2.6, rehost:waystone:apothecary_physick_post 82.3/2.6, rehost:craft:forge 24.2/2.6, rehost:prop:flagon_kitchen 37.4/2.6, rehost:prop:wise_bench 50.1/2.6, rehost:prop:weavers_loom 37.2/2.6, rehost:prop:potters_yard 49.0/2.6, comp:card:comp_maren 1.0/2.4, comp:card:comp_bram 2.9/2.4, comp:card:comp_vespera 4.5/2.4, faction_hall 20.7/2.6, rumours:sign:0 3.6/3.0, deeds:board 18.9/3.0, deeds:granary 9.7/6.5)
FAIL FC9 after a deed, talk gives each companion's own words (two differ)  [{  }]
PASS FC10 0 orphan nodes after the valley is torn down  [delta=0]
FIX COMPANIONS: 10/11 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_fix_crime** (rc=0, 327 s)
```
FIX CRIME: 14/14 passed
```

**test_fix_forge** (rc=0, 201 s)
```
PASS FF8 0 SCRIPT ERRORs
```

**test_fix_lessons** (rc=0, 263 s)
```
PASS LS8 0 SCRIPT ERRORs
```

**test_life_factions** (rc=0, 1400 s)
```
PASS F10 slept until the council sat on the living clock; cried in town and nailed to the notice board  [The crier of Belorgard: the council of the Empire of Osuric has passed 'Fund Town Watch' (5-0). The watch pays up to half again for a shift on the road, the funds running down over 28 days.]
PASS F11 the town changes, bounded: stall prices and the watch's pay follow what the council passed  [tariff true grain 3->2 (8 goods cheaper, relief 1500 bp) | watch true shift 27 cp (base 18) | 108 before]
LIFE FACTIONS: 17/17 passed
```

**test_life_lines** (rc=1, 171 s)
```
FAIL LN7 F5, forgotten, F9: the sentences heard today are known again  [635, 637]
LIFE LINES: 6/7 passed
(tail)
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
FAIL LN7 F5, forgotten, F9: the sentences heard today are known again  [635, 637]
PASS LN2 planted fault: the memory across mouths off, and the measure is over its limit  [190 of 721 = 0.264]
PASS LN3 guards idle, the weather and quirks: twelve lines or more  [{ "bark.idle.guard": [23, 39], "bark.weather": [30, 183], "bark.quirk": [0, 160] }]
PASS LN4 26 people: each nature told with its reason, only while it holds, and no slips of grammar  [thin=[] stay=[] slips=[]]
PASS LN5 26 people, four days: one trade each, the one of their title, in this town; three rivals for the guild seat, each naming another  [[] { "marta_quillfeather": ["innkeeper"], "orin_forge": ["smith"], "maelis_coin": ["merchant"], "vela_loom": ["weaver"], "dain_copper": ["broker"], "tessa_road"
PASS LN6 the odds of Charm follow the skill and the listener  [{ "plain": 0.42375, "skilled": 0.5025 } { "ser_aldric": 0.5801875, "wendel_marsh": 0.4276875 }]
LIFE LINES: 6/7 passed
```

**test_life_lines_as_before** (rc=0, 181 s)
```
LIFE LINES: 7/7 passed
```

**test_life_skills** (rc=0, 213 s)
```
LIFE SKILLS: 13/13 passed
```

**Taken by GT8, 03:19 UTC: test_life_skills, test_life_factions, test_fix_forge, test_fix_lessons, test_fix_crime, test_life_bond, test_life_lines, test_fix_companions.** What is not named here is free.

**test_fix_companions: 10 of 11, FC9 "after a deed, talk gives each companion's own words" got none at all ({ }).** It and test_life_bond are asked anew on 2b3d5dc3 (0101_033400_t-player7-p4); they are played there and no more here.

**test_life_lines: 6 of 7; LN7, and by reading it is the test.** It counts the sentences heard (635), then presses F5, and after F9 wants exactly the same ones; it finds 637, two MORE, none lost by the count. Between the count and the save some frames pass, and in a hall full of people two more lines can be said in them. The row should ask that none of `before` is missing, or take the count after the save. In the old room fewer people speak; `as_before` follows.

**test_life_lines as_before: 7 of 7** (LN7 537 and 537), as the reading above expects of the quieter old room.

**Of the eight: test_life_skills, life_factions (1400 s), fix_forge, fix_lessons and fix_crime are green;** life_lines and fix_companions as told; life_bond went to 0101_033400. GT8 is through with this list.

