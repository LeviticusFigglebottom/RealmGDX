# Result 0101_idle_z-2b_gt6 (FINAL, complete, by GT6)
- branch: claude/cloud-z-p4-2b @ c8fdc7b2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **44 pass, 9 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 9

taken by GT6, 16:45 UTC: test_save_released_formats, test_every_store_read_back, test_save_scale_recovery_and_migration, test_map_old_save, test_save_over_a_card, test_wild_encounter_save, test_wolves_wary, test_every_foe_hurts, test_town_voices_live, test_z_audit2, test_hamlet_play, test_hamlet_board, test_story_town, test_hungry_night, test_gear_on_back, test_board_air, test_ride_pose; and since 17:35 UTC: test_z_belorgard_fit, test_homes_inside, test_m5_structures_integrated, test_town_home_visits, test_at_ease, test_shoulder_closed, test_shot_as_drawn, test_orientation_never_sticks, test_wagon_and_boy, test_first_ten_minutes, test_z_one_on_the_way, test_db_site_after, test_db_loot_rules, test_n_tavern_e2e, test_sk_river, test_out_of_the_water, test_free_goal, test_hurt_and_fight, test_room_upstairs, test_stories_journey. **What is not named here is free.**

Not asked for: the queue is empty and STATUS_Z (section 5) says that the tip of preview 2b has had few suites and that the saves were opened before DB, the sword and PERF came in. So: the saves first, then the first evening, the fights, the long journeys and the gear on the tip as it stands (c8fdc7b2). GT10 has the pages, the talks and the hands (0101_idle_z-2b_gt10); nothing of theirs is run twice. As soon as a lane asks for something, that goes first.

**17:08 UTC, the saves on the tip c8fdc7b2, with DB, the sword and PERF in it: five of five green** (save_released_formats, save_scale_recovery_and_migration, map_old_save, save_over_a_card, wild_encounter_save). The sixth, every_store_read_back, follows.

**17:35 UTC: the first fourteen are all green,** the six of the saves (every_store_read_back with them), wolves_wary, every_foe_hurts, town_voices_live (Y's silent towns: three people without a word on older commits, none here), z_audit2, story_town, gear_on_back, board_air, ride_pose. The second helping follows what 2b has changed: gear, arrival, dungeons, houses, the inn's evening, foes in water.

**test_m5_structures_integrated on c8fdc7b2: 120 green, one red, OLDER: S6, a site of culture "hearthfolk" is mapped to "fjordfolk".** The same 120 and 1 stand in the runs of 29 and 30 December (939a, d139848c, 7d50c6d8, 8622dc8d). Nothing of 2b.

**17:55 UTC, FOR Z AND MQ: test_hamlet_play is red on preview 2b and on the named head 66d7fd86, in the same rows (HP3, HP4, HP6).** CORRECTION, 18:08: I wrote that it is a player's trouble and not the test's; that is not known yet. The villages' library on these commits looks at the first page of a talk only, and the question may stand one page deeper, under "I have some questions" (so GT4 found it on a5ad306e). A copy that reads both pages, and asks again the next morning, runs on 66d7fd86 now. HP4, HP6: in Fenarbrook (the stone that was sent back) he looks at the open cut, goes back to the quarrier who is to tell him what lies in it, as his goal says, and the question is not on the page; five times. So the village's matter stands still for that day at least. HP3 is red besides: nobody of the village can be asked (GT4 has shown that row to be the play's own, 0101_075224).
**MQ has found and cured it:** 67aab64f46 ("whoever is sent back to somebody with something new to ask finds the question there, though he asked this morning"), with what it rests on in `claude/cloud-mq-join` 94fe94f03c, READY, on the named head, the suite green on it (GT9, 0101_103000). **2b does not have it;** STATUS_Z counts MQ's join for SK's join only. Two runs say the rest, they go first here: the named head 66d7fd86 as it is, and 2b with MQ's join (a local trial, nothing pushed: one clash, `said_first.rank` in data/dialogue/talk_menu.json).

**18:00 UTC: test_hamlet_board is red on c8fdc7b2 at its first step (HO1); there it is the TEST that is old.** It wants the village's notice as the guided road's last word, and since 31 December that road is Wilkin's line and has none; MQ has written the row anew (94fe94f0: as soon as he goes his own way the line of one with nothing in hand names a village). The rest of the suite is not reached on 2b. Green on 94fe94f0 and on 070e4a28; 2b with MQ's join is asked for it too.

**test_z_one_on_the_way on c8fdc7b2: OW3 red, the TEST's, known** (as on f20781d5 and 44d5866a by another runner's word): it looks for a great story by the way in the first evening, and since 31 December none stands there. The walk is right: the next one (the hound) comes up, and only it, and the first still answers. T's `cloud-t-newhall` has the row written anew (706bb134).
Besides green: orientation_never_sticks, wagon_and_boy.

**18:25 UTC, ANSWERED: nobody is stuck in Fenarbrook; what he was sent to ask stands one page deep.** On 66d7fd86 the quarrier's page was read in full, twice, the second time the next morning, both alike:
- first page: what he can do about the stone without having heard anything (`hamlet:do:hamlet_1:shut`), "I have some questions", goodbye;
- under the questions, FIRST in the list: `hamlet:ask:hamlet_1`, the one his goal sends him for.
So the matter can be played to its end on the head and on 2b, by one press more; the suite is red because its library reads the first page alone. What is left of it for a player: his goal says "ask Winett what lies in the cut", and the page that opens offers him to settle the matter instead and hides the asking.
**With MQ's join in 2b that is cured:** on my trial of both test_hamlet_play is green whole, to the day after (1298 s), the question is on the first page, and every script loads (4b08fcdd, local). **For Z: `claude/cloud-mq-join` 94fe94f03c goes into 2b with one clash, `said_first.rank` in data/dialogue/talk_menu.json, and there 2b's side has everything already: take it whole.** Whether it goes in is yours and the lead's to say; it is 63 files.


Besides green on c8fdc7b2: sk_river, hurt_and_fight, room_upstairs, hungry_night.

**test_free_goal on c8fdc7b2: GL0, six rows red, OLDER (the same six and no others on 5d4dc371, e871b9b6 and b10f8c60; GT4 and QUESTS know them).** The villages' own words for one with nothing in hand are not shown on the goal line. Cured by `valley_hamlets.gd` of MQ's 6c2de967aa (GT4, 0101_083644), which is in MQ's join; green on 037e72eb, f2cd6525 and 070e4a28. **So MQ's join would mend two suites of 2b, this one and hamlet_play.** It is asked of the trial tree as well.
Green besides: z_belorgard_fit, shoulder_closed, first_ten_minutes.

**test_stories_journey on c8fdc7b2: 14 red, OLDER and the test's,** the same 14 as on ba75789d last night (GT6, 0101_062853): no great story comes while the first task is open, and the test does not say no to Marta first. MQ has mended it; green on d99280f3, MQ's join. Asked of the trial tree too, the third suite MQ's join would clear, with hamlet_board the fourth.

**19:22 UTC, FOR Z, the sum: with MQ's join (94fe94f03c) preview 2b loses four red suites and gains none that was asked.**

| suite | 2b, c8fdc7b2 | 2b with MQ's join (local trial 4b08fcdd) |
|---|---|---|
| test_hamlet_play | 3 red: the asked question stands a page deep | green, 1298 s |
| test_hamlet_board | HO1 red, old test, nothing after it reached | green, 1041 s |
| test_free_goal | 6 red: the villages' own words are not shown | green, 397 s |
| test_stories_journey | 14 red, old test | green, 283 s |
| test_every_script_loads | (GT10) | green |

Two of the four are a player's: the villages' words on the goal line, and the question he was sent for on the first page. **20:05 UTC, asked besides on the trial and all green:** first_evening_keys, first_evening_hall, orientation_live, talk_menu, talk_scenes, save_released_formats, every_store_read_back, quest_where and your reach_evening. So 14 of 14 suites asked on 2b with MQ's join are green. Not asked there: the gear, the fights, the long walks and the wild villains.


**19:35 UTC, test_out_of_the_water on c8fdc7b2: five red, OLDER: the same five rows as on 86ae5988 and in the runs of 25 and 30 December** (OW4 planted; OW8 cloth and plate 2 of 54 places over 10 s; OW6 2 and 2). With the key held straight on nobody is held (OW1, OW2: 0 of 54). Steered as a player does, in plate, one place keeps him the test's whole 60 s; that too stood in the runs of 30 December (GT8), not in the one of 86ae5988 (24.3 s).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_save_released_formats | c8fdc7b2 | pass | 54 | 3.7 | 0 |
| test_every_store_read_back | c8fdc7b2 | pass | 482 | 5.6 | 0 |
| test_save_scale_recovery_and_migration | c8fdc7b2 | pass | 46 | 3.7 | 0 |
| test_map_old_save | c8fdc7b2 | pass | 205 | 5.2 | 0 |
| test_save_over_a_card | c8fdc7b2 | pass | 140 | 5.0 | 0 |
| test_wild_encounter_save | c8fdc7b2 | pass | 674 | 5.6 | 0 |
| test_wolves_wary | c8fdc7b2 | pass | 167 | 4.9 | 0 |
| test_every_foe_hurts [--fixed-fps 60] | c8fdc7b2 | pass | 139 | 4.9 | 0 |
| test_town_voices_live | c8fdc7b2 | pass | 716 | 6.2 | 0 |
| test_z_audit2 | c8fdc7b2 | pass | 261 | 6.1 | 0 |
| test_hamlet_play | c8fdc7b2 | **FAIL** rc=1 | 849 | 6.0 | 0 |
| test_hamlet_board | c8fdc7b2 | **FAIL** rc=1 | 177 | 5.3 | 0 |
| test_story_town | c8fdc7b2 | pass | 40 | 3.5 | 0 |
| test_hungry_night | c8fdc7b2 | pass | 377 | 5.6 | 0 |
| test_gear_on_back [--fixed-fps 60] | c8fdc7b2 | pass | 58 | 3.7 | 0 |
| test_board_air [--fixed-fps 60] | c8fdc7b2 | pass | 74 | 3.7 | 0 |
| test_ride_pose | c8fdc7b2 | pass | 44 | 3.6 | 0 |
| test_z_belorgard_fit | c8fdc7b2 | pass | 1388 | 4.7 | 0 |
| test_homes_inside | c8fdc7b2 | pass | 106 | 3.8 | 0 |
| test_m5_structures_integrated [--fixed-fps 60] | c8fdc7b2 | **FAIL** rc=1 | 239 | 3.7 | 0 |
| test_town_home_visits | c8fdc7b2 | pass | 42 | 3.6 | 0 |
| test_at_ease [--fixed-fps 60] | c8fdc7b2 | pass | 187 | 3.8 | 0 |
| test_shoulder_closed | c8fdc7b2 | pass | 435 | 3.8 | 0 |
| test_shot_as_drawn [--fixed-fps 60] | c8fdc7b2 | pass | 313 | 5.4 | 0 |
| test_orientation_never_sticks | c8fdc7b2 | pass | 46 | 3.4 | 0 |
| test_wagon_and_boy | c8fdc7b2 | pass | 177 | 5.3 | 0 |
| test_first_ten_minutes | c8fdc7b2 | pass | 437 | 6.6 | 0 |
| test_z_one_on_the_way | c8fdc7b2 | **FAIL** rc=1 | 193 | 5.7 | 0 |
| test_db_site_after | c8fdc7b2 | pass | 50 | 3.7 | 0 |
| test_db_loot_rules | c8fdc7b2 | pass | 44 | 3.7 | 0 |
| test_n_tavern_e2e [--fixed-fps 60] | c8fdc7b2 | pass | 235 | 5.5 | 0 |
| test_sk_river | c8fdc7b2 | pass | 279 | 5.4 | 0 |
| test_out_of_the_water | c8fdc7b2 | **FAIL** rc=5 | 2249 | 5.4 | 0 |
| test_free_goal | c8fdc7b2 | **FAIL** rc=6 | 347 | 6.8 | 0 |
| test_hurt_and_fight | c8fdc7b2 | pass | 112 | 4.9 | 0 |
| test_room_upstairs | c8fdc7b2 | pass | 157 | 5.2 | 0 |
| test_stories_journey | c8fdc7b2 | **FAIL** rc=14 | 239 | 5.3 | 0 |
| test_hamlet_play (the_named_head) | 66d7fd86 | **FAIL** rc=1 | 795 | 6.1 | 0 |
| test_hamlet_play (2b_with_MQs_join) | 4b08fcdd | pass | 1298 | 6.6 | 0 |
| test_every_script_loads (2b_with_MQs_join) | 4b08fcdd | pass | 136 | 3.7 | 0 |
| test_hamlet_board (2b_with_MQs_join) | 4b08fcdd | pass | 1041 | 6.4 | 0 |
| test_hamlet_play_gt6copy (where_is_the_question) | 66d7fd86 | **FAIL** rc=1 | 794 | 5.9 | 0 |
| test_free_goal (2b_with_MQs_join) | 4b08fcdd | pass | 397 | 6.8 | 0 |
| test_stories_journey (2b_with_MQs_join) | 4b08fcdd | pass | 283 | 5.3 | 0 |
| test_first_evening_keys (2b_with_MQs_join) | 4b08fcdd | pass | 319 | 6.7 | 0 |
| test_first_evening_hall (2b_with_MQs_join) | 4b08fcdd | pass | 381 | 5.8 | 0 |
| test_orientation_live (2b_with_MQs_join) | 4b08fcdd | pass | 317 | 5.3 | 0 |
| test_talk_menu (2b_with_MQs_join) | 4b08fcdd | pass | 508 | 6.5 | 0 |
| test_talk_scenes (2b_with_MQs_join) | 4b08fcdd | pass | 173 | 6.3 | 0 |
| test_save_released_formats (2b_with_MQs_join) | 4b08fcdd | pass | 52 | 3.7 | 0 |
| test_every_store_read_back (2b_with_MQs_join) | 4b08fcdd | pass | 413 | 5.5 | 0 |
| test_quest_where (2b_with_MQs_join) | 4b08fcdd | pass | 157 | 4.8 | 0 |
| test_reach_evening (2b_with_MQs_join) | 4b08fcdd | pass | 526 | 6.0 | 0 |

**test_hamlet_play** @ c8fdc7b2 (rc=1, 849 s)
```
FAIL HP3 one who has no part in it says whom to ask; the journal has it, and its place  [ | ]
FAIL HP4 the goal led him to its people, outside, and into Uliamund  [{ "quarrier": 6, "hewer": 1, "trace": 1 } marks ["rich", "returned", "met_quarrier", "knew", "met_hewer", "found"]]
FAIL HP6 it ends by his word: ''; the village looks other than it did  [ | ["cart_body", "rubble", "rubble", "rubble"]]
ok   HP9 no SCRIPT ERROR  [[]]
HAMLET PLAY seed 5: 3 FAILED
SUMMARY 6/9
```

**test_hamlet_board** @ c8fdc7b2 (rc=1, 177 s)
```
FAIL HO1 the road's last word: Ask about Ithenholt, south of here: a cart came in there by itself, and nobody asks after the driver. Their notice hangs on the board.  [true 0 ["Find work in town: the notice board by the market cross, or ask at the Flagon."]]
ok   HO8 no SCRIPT ERROR  [[]]
HAMLET BOARD seed 1: 1 FAILED
SUMMARY 1/2
```

**test_m5_structures_integrated [--fixed-fps 60]** @ c8fdc7b2 (rc=1, 239 s)
```
  [FAIL] S6: Chronicle SiteDescriptor (int culture 0..10, culture_map, plan_seed, gore_level) — culture=hearthfolk mapped=fjordfolk seed=987654 gore=full
=== M5 STRUCTURES INTEGRATED SUMMARY: 120 passed, 1 failed (195934 ms) -> FAIL ===
```

**test_z_one_on_the_way** @ c8fdc7b2 (rc=1, 193 s)
```
FAIL OW3 then the next, and only the next; the first still answers -- [["stray hound", "companion comp_alden"], { "companions": -9, "companions#comp_alden": -9, "pets": 22 }]
```

**test_out_of_the_water** @ c8fdc7b2 (rc=5, 2249 s)
```
  [FAIL] OW4 :: the same 7 with them, 0 kg: 0 hold him, he goes up 6
  [FAIL] OW8 :: steered as a player does, 0 kg: 2 of 54 places keep him over 10 s, the longest 20.5 s
  [FAIL] OW8 :: steered as a player does, 45 kg: 2 of 54 places keep him over 10 s, the longest 60.0 s
  [FAIL] OW6 :: in cloth he comes to stand dry on a low ledge and no further at 2 places, 0 at most
  [FAIL] OW6 :: in plate at 2, 0 at most
OUT OF THE WATER: 5 FAILED
```

**test_free_goal** @ c8fdc7b2 (rc=6, 347 s)
```
FAIL GL0 at (8.0, 12.0) the villages' own words stand  [["", "Find work in town: the notice board by the market cross, or ask at the Flagon."]]
FAIL GL0 and the compass is theirs  [[(-16.0, 0.0, -10.8125), (inf, inf, inf)]]
FAIL GL0 at (-48.0, -348.0) the villages' own words stand  [["", "Quenuven lies north of here. Ask there for work."]]
FAIL GL0 and the compass is theirs  [[(-80.0, 21.76198, -580.0), (inf, inf, inf)]]
FAIL GL0 at (-80.0, -580.0) the villages' own words stand  [["", "Quenuven has work for willing hands, at The Lantern and Rope: Ask for an odd job (an hour\'s carrying)."]]
FAIL GL0 and the compass is theirs  [[(-79.63432, 23.75, -592.4124), (inf, inf, inf)]]
free_goal: 33 checks, 6 failed
```

**test_stories_journey** @ c8fdc7b2 (rc=14, 239 s)
```
FAIL SJ1 one lead waits at the Flagon (Captain Joss Varrow); nothing in the journal yet; the tie is the creator's tie  [meetings=[] partner=0 tie={ "kind": "figure", "ref": 0, "name": "Captain Joss Varrow", "rule": "past", "past": "market_craft" } past={ "past": "sellsword", "tie": "debt_owed", "family": "market_craft" }]
FAIL SJ2a the interact key names Captain Joss Varrow  [ | ]
FAIL SJ2b the card offers a way in, not now, a refusal, and the sellsword's own question  [[]]
FAIL SJ3 the line is in the journal: who, where, why
FAIL SJ3b the goal line names the meeting that is due, before the guided road's errand; planted: without it the road's stands  [["Find a bed for the night at the Sunken Flagon.", "Find a bed for the night at the Sunken Flagon."]]
FAIL SJ4 paying the collector takes 60 from the purse  [[] 130 -> 130 ]
FAIL SJ5 each meeting is where the journal says and moves the line on  [["flagon:false->s1", "hall:false->s1", "cottage:false->s1", "flagon:false->s1"]]
FAIL SJ6 save and load in the middle of the line keep it exactly  [ ]
FAIL SJ7m nights slept through count: the town's market day comes, the same for its people, its stalls and the story  [[false, 1996, 1996]]
FAIL SJ7a the oath and both names: the journal is settled, the board proclaims, the world is marked  [[] status= marks={  }]
FAIL SJ7b the singer on the Flagon's porch sings it  [comp:ask:comp_hilda true]
FAIL SJ8 planted: a forged choice is refused and changes nothing  [{ "ok": false, "why": "bad_choice" }]
FAIL SJ11 he falls in with the column: three days on he stands before the sergeant, and nobody went by the Flagon  [[["leave", "join"], 1996, 1996, "[@interact] Speak with Big Harl", "The War: spend the day in camp with Big Harl, at the training yard, by day.", "{ \"player_slot\": 0, \"hunger\": 0.0, \"thirst\": 0.0, \"fatigue\": 0.0, \"warmth\": 100.0, \"cleanliness\": 100.0, \"wetness\": 0.0, \"cold\": 0.0, \"stamina_regen_mult\": 1.0, \"will_regen_mult\": 1.0, \"vision_blur\": 0.0, \"exhausted_downed\": false, \"cooked_buffs\": [], \"diseases\": {  }, \"immunities\": {  }, \"warnings\""]]
FAIL SJ11p planted: the same words without the card pass no time  [{ "ok": false, "why": "no_card" }]
SUMMARY 4/18
```

**test_hamlet_play (the_named_head)** @ 66d7fd86 (rc=1, 795 s)
```
FAIL HP3 one who has no part in it says whom to ask; the journal has it, and its place  [ | ]
FAIL HP4 the goal led him to its people, outside, and into Uliamund  [{ "quarrier": 6, "hewer": 1, "trace": 1 } marks ["rich", "returned", "met_quarrier", "knew", "met_hewer", "found"]]
FAIL HP6 it ends by his word: ''; the village looks other than it did  [ | ["cart_body", "rubble", "rubble", "rubble"]]
ok   HP9 no SCRIPT ERROR  [[]]
HAMLET PLAY seed 5: 3 FAILED
SUMMARY 6/9
```

**test_hamlet_play_gt6copy (where_is_the_question)** @ 66d7fd86 (rc=1, 794 s)
```
FAIL HP3 one who has no part in it says whom to ask; the journal has it, and its place  [ | ]
FAIL HP4 the goal led him to its people, outside, and into Uliamund  [{ "quarrier": 9, "hewer": 1, "trace": 1 } marks ["rich", "returned", "met_quarrier", "knew", "met_hewer", "found"]]
FAIL HP6 it ends by his word: ''; the village looks other than it did  [ | ["cart_body", "rubble", "rubble", "rubble"]]
ok   HP9 no SCRIPT ERROR  [[]]
HAMLET PLAY seed 5: 3 FAILED
SUMMARY 6/9
```

test_hamlet_play_gt6copy (where_is_the_question) @ 66d7fd86, lines asked for:
```
GT6 d36197 14:00 day 36197: what his page offers
GT6   first page: { "hamlet:do:hamlet_1:shut": Choice1:<Button#46538839607762>, "menu:questions": Choice2:<Button#46538957048743>, "farewell": Choice3:<Button#46539074488774> }
GT6   under the questions: { "hamlet:ask:hamlet_1": Choice1:<Button#46547496651217>, "topic:rumours": Choice2:<Button#46547614091719>, "people:72057594037927940": Choice3:<Button#46547731532243>, "topic:self": Choice4:<Button#46547848972739>, "menu:more": Choice5:<Button#46547966413248>, "menu:back": Choice6:<Button#46548083853757> }
GT6 the next morning: d36198 12:00 day 36198
GT6 d36198 12:00 day 36198: what his page offers
GT6   first page: { "hamlet:do:hamlet_1:shut": Choice1:<Button#47242543155645>, "menu:questions": Choice2:<Button#47242660560897>, "farewell": Choice3:<Button#47242778036668> }
GT6   under the questions: { "hamlet:ask:hamlet_1": Choice1:<Button#47251284089538>, "topic:rumours": Choice2:<Button#47251401525696>, "people:72057594037927940": Choice3:<Button#47251518966202>, "topic:self": Choice4:<Button#47251636406807>, "menu:more": Choice5:<Button#47251753847235>, "menu:back": Choice6:<Button#47251871287763> }
```
