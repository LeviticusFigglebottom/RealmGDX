# Result 1224_233500_switch-wild_gt10 (part, 4 to come, by GT10)
- branch: claude/cloud-t-switch @ d7bfed25; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **13 pass, 8 red, 4 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 17

**Taken by GT10, 23:27 UTC: test_wild_director, test_wild_encounters_journey, test_wild_evenings_journey, test_wild_evenings_journey_2, test_wild_evenings_journey_3, test_toll_takers_strike, test_wild_hunt_journey, test_wild_places_journey, test_wild_places_reach, test_wild_places_change, test_valley_memory_data, test_valley_memory_journey.** What is not named here is free (ten suites). REALM_REGION is unset; a red row runs once more with REALM_REGION=0 (tag in its name).

**From 00:08 UTC on claude/pc-country-on 4d04747b (T's word): the commit is in each row.**

**test_wild_evenings_journey and _3, 14 of 20 each: the same three rows in all four worlds (old_empire, dark_age, frontier_colonies, daggerfall_classic), nothing by chance.** First meeting, prompt, card and words are right (EJ0 to EJ2). Then:
- EJ3: after F9 some answers find "no card" (pay and rob; talk and rob; help, talk and rob). EJ4 and EJ5 follow from it: the last answer is never given, so the log has no row and nobody tells the tale.
- **It is the switch's: with REALM_REGION=0 the same world (old_empire, seed 11) is green, 10 of 10** (one world of six; the rows are the same in every world).
- **Cause: the test does not wait for the arrival.** After F9 it waits 8 frames and presses E (`_speak`), but with the country on he is held 1.4 to 1.5 s until the ground is live, and the key does nothing meanwhile. The proof is in the row itself: after "pay: no card" the test goes on WITHOUT another F9, and the next answer (talk) finds its card at once, because by then he has been set down. So the key works as soon as he stands.
- Mend for the test: after each F9 (three places in test_wild_evenings_journey.gd: lines 279, 304, 331) wait until `not world.is_held(player)` (valley_world.gd has it). For the game it is a small thing to judge: for a second and a half after a load E is swallowed without a word.
- The load itself is one frame of 52 to 62 s here (three such games on four cores); a number, no verdict.
- Clock: these suites took 1317 and 1631 s with the country on. They are made for half an hour (their own head says so), 1500 s would have cut the first though it ended by itself.
- _2 is the same, 16 of 20: free_cities as above (bribe, rob). In shattered_provinces serve and avoid find no card, but the last answer does, and there EJ4 and EJ5 are green: so those two rows really are only the consequence of EJ3.

**test_wild_places_journey (4d04747b), 12 of 13: WJ1 counts, and the country's places are in the list now.** `plan_list` holds 43 places, 13 of the valley (`wp:`) and 30 of the country (`wc:`); the row wants at most the valley's own `max_places`. Everything played is green: prompts, cards, acts, saves. The row should count the valley's own places (`wp:` ids) only. A run with REALM_REGION=0 follows and says whether that is all.

**test_wild_hunt_journey (4d04747b), 12 of 13: HJ8, and the game does right.** The row wants exactly two deer lying there at F5; three lie there. All three come back with F9, all three are dressed (7 of meat, 3 hides), the ground's number is the same. So one deer more has died before that point than the test shot for. The run with REALM_REGION=0 follows.

**00:30 UTC, the rest of the list too, so all of it is GT10's:** test_wild_scenic_reach, test_wild_scenic_stand, test_onward_journey, test_villain_roll, test_villains_journey, test_villain_ears, test_villains_hear_journey, test_onward_villages, test_place_troubles_journey, test_place_troubles_journey_2.

test_toll_takers_strike and test_wild_places_change (4d04747b): the runner was restarted beside them, so their verdicts are from the suites' own summaries, the exit codes were not read.

00:45 UTC: the second runs with REALM_REGION=0 of test_wild_places_journey and test_wild_hunt_journey are left out: T has mended both tests on claude/cloud-t-switch (1225_004500_switch-go). The order of what is left here follows that page.

**test_valley_memory_journey, 10 of 11: MJ0 is red (43 places, 16 allowed; not run with REALM_REGION=0, the number says it) for the same count as WJ1 of test_wild_places_journey** (line 134: `pl.plan_list.size() <= max_places`; the list holds the country's `wc:` places too). The stone and the dark place both stand where they should, each of an event of this world's own. T's mend of WJ1 wants doing here too: count the `wp:` places only.

**test_onward_villages is red almost throughout with the country on, and it tests something the country has replaced.** It plays the trip that builds the valley anew as another town (`AwayTown`), by the developer's switch `rebuild_trips`. With the country on `roads_shut()` is empty (VW12: "today the roads are shut" is no longer so) and a trip leads to a real town in the same world (valley_road_travel.gd, `w.region != null`). So nothing is rebuilt: the home town's people are still in the list (VW2, VW6), there is no elder of an away town and no trouble of its (VW3, VW5, VW8), and the arrival card has no words of ValleyVillages (VW1: "Halafell (, rich)").
- Then a script error, line 450 (`hungry["towns"][tk]`, the away town's key is ""), after which the suite never ends; stopped after 17 minutes.
- For the lane: pin the suite to REALM_REGION=0, or ask it of the country's own towns. **For the lead: Y's towns with their elders and troubles (ValleyVillages) hang on the rebuilt trip alone, so with the country on nobody meets them.** Read off the code and this log, not played by hand.
- With REALM_REGION=0 the suite is green, so it is the switch and nothing else.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wild_director | d7bfed25 | pass | 38 | 2.6 | 0 |
| test_wild_encounters_journey | d7bfed25 | pass | 317 | 3.9 | 0 |
| test_wild_evenings_journey | d7bfed25 | **FAIL** rc=1 | 1631 | 4.4 | 0 |
| test_wild_evenings_journey_2 | d7bfed25 | **FAIL** rc=1 | 1441 | 4.6 | 0 |
| test_wild_evenings_journey_3 | d7bfed25 | **FAIL** rc=1 | 1317 | 4.4 | 0 |
| test_toll_takers_strike | 4d04747b | pass | 802 | 4.5 | 0 |
| test_wild_hunt_journey [--fixed-fps 60] | 4d04747b | **FAIL** rc=1 | 590 | 4.3 | 0 |
| test_wild_places_journey | 4d04747b | **FAIL** rc=1 | 365 | 4.3 | 0 |
| test_wild_places_reach | 4d04747b | pass | 231 | 4.1 | 0 |
| test_wild_places_change | 4d04747b | pass | 505 | 4.2 | 0 |
| test_valley_memory_data | 4d04747b | pass | 42 | 2.6 | 0 |
| test_valley_memory_journey [--fixed-fps 60] | 4d04747b | **FAIL** rc=1 | 379 | 4.2 | 0 |
| test_wild_evenings_journey -- preset=old_empire seed=11 (REALM_REGION=0) | d7bfed25 | pass | 636 | 4.5 | 0 |
| test_wild_scenic_reach | 4d04747b | pass | 223 | 4.3 | 0 |
| test_wild_scenic_stand | 4d04747b | **CUT at 1981 s** | 1981 | 4.6 | 0 |
| test_onward_journey | 4d04747b | pass | 552 | 4.2 | 0 |
| test_villain_roll | 4d04747b | pass | 655 | 2.6 | 0 |
| test_villains_journey | 4d04747b | pass | 293 | 4.1 | 0 |
| test_onward_villages | 4d04747b | **FAIL** rc=-15 | 1050 | 4.3 | 1 |
| test_place_troubles_journey | 4d04747b | pass | 450 | 4.8 | 0 |
| test_onward_villages (REALM_REGION=0) | 4d04747b | pass | 555 | 4.5 | 0 |

**test_wild_evenings_journey** @ d7bfed25 (rc=1, 1631 s)
```
FAIL EJ3 old_empire: every answer by its button does what the table says  [["pay: no card", "rob: no card"]]
FAIL EJ4 old_empire: answered, F5, F9: they are gone for good, the log has them once, what came of it is still to be told  [rows 0; '']
FAIL EJ5 old_empire: the next people met tell of 'evening_milestone', once, also over F5 and F9  [["You walk with them a mile. Their leader says: They say the realms are at peace, for now.", "You walk with them a mile. Their leader says: They say the realms are at peace, for now."]]
PASS EJ6 old_empire: no SCRIPT ERROR  [[]]
FAIL EJ3 dark_age: every answer by its button does what the table says  [["pay: no card", "rob: no card"]]
FAIL EJ4 dark_age: answered, F5, F9: they are gone for good, the log has them once, what came of it is still to be told  [rows 0; '']
FAIL EJ5 dark_age: the next people met tell of 'evening_ember', once, also over F5 and F9  [["You walk with them a mile. Their leader says: They passed two farms with no smoke and no d", "You walk with them a mile. Their leader says: They passed two farms with no smoke and no d"]]
PASS EJ6 dark_age: no SCRIPT ERROR  [[]]
```

**test_wild_evenings_journey_2** @ d7bfed25 (rc=1, 1441 s)
```
FAIL EJ3 free_cities: every answer by its button does what the table says  [["bribe: no card", "rob: no card"]]
FAIL EJ4 free_cities: answered, F5, F9: they are gone for good, the log has them once, what came of it is still to be told  [rows 0; '']
FAIL EJ5 free_cities: the next people met tell of 'evening_bill', once, also over F5 and F9  [["You walk with them a mile. Their leader says: They say the realms are at peace, for now.", "You walk with them a mile. Their leader says: They say the realms are at peace, for now."]]
PASS EJ6 free_cities: no SCRIPT ERROR  [[]]
FAIL EJ3 shattered_provinces: every answer by its button does what the table says  [["serve: no card", "avoid: no card"]]
PASS EJ6 shattered_provinces: no SCRIPT ERROR  [[]]
```

**test_wild_evenings_journey_3** @ d7bfed25 (rc=1, 1317 s)
```
FAIL EJ3 frontier_colonies: every answer by its button does what the table says  [["talk: no card", "rob: no card"]]
FAIL EJ4 frontier_colonies: answered, F5, F9: they are gone for good, the log has them once, what came of it is still to be told  [rows 0; '']
FAIL EJ5 frontier_colonies: the next people met tell of 'evening_frame', once, also over F5 and F9  [["You walk with them a mile. Their leader says: They say the realms are at peace, for now.", "You walk with them a mile. Their leader says: They say the realms are at peace, for now."]]
PASS EJ6 frontier_colonies: no SCRIPT ERROR  [[]]
FAIL EJ3 daggerfall_classic: every answer by its button does what the table says  [["help: no card", "talk: no card", "rob: no card"]]
FAIL EJ4 daggerfall_classic: answered, F5, F9: they are gone for good, the log has them once, what came of it is still to be told  [rows 0; '']
FAIL EJ5 daggerfall_classic: the next people met tell of 'evening_map', once, also over F5 and F9  [["You walk with them a mile. Their leader says: They speak of the Republic of Elumere at war", "You walk with them a mile. Their leader says: They speak of the Republic of Elumere at war"]]
PASS EJ6 daggerfall_classic: no SCRIPT ERROR  [[]]
```

**test_wild_hunt_journey [--fixed-fps 60]** @ 4d04747b (rc=1, 590 s)
```
FAIL HJ8 F9 brings back what lies there and the ground's number; dressed: meat and two hides  [[1099511628353, 1099511628355, 1099511628356] -> [1099511628353, 1099511628355, 1099511628356]; n 7.03 7.03; meat 0 -> 7, hides 3; ["You dress the deer and pack 3 of meat and the hide. Nobody saw. By the Crown\'s Greenwood it was Maud of Nororias\'s game all the same.", "You dress the deer and pack 2 of meat and the hide. Nobody saw. By the Crown\'s Greenwood it was Maud of Nororias\'s game all the same.", "You dress the deer and pack 2 of meat and the hide. Nobody saw. By the Crown\'s Greenwood it was Maud of Nororias\'s game all the same."]]
```

**test_wild_places_journey** @ 4d04747b (rc=1, 365 s)
```
FAIL WJ1 the valley's wild places, the shrine among them, and its nests and grounds  [43 places, 8 nests/grounds]
```

**test_valley_memory_journey [--fixed-fps 60]** @ 4d04747b (rc=1, 379 s)
```
FAIL MJ0 the picture stone and the dark place stand in the valley, each of an event of this world's own  [founding at (-12.0, 2.0, -84.0): 'The Empire of Osuric is founded at Pellaemund under Maud of Nororias.', year 0 | gibbet at (12.0, 4.0, 84.0): 'The threat to Pellaemund is ended.', year 5 | nearest other 73 m, 43 places]
PASS MJ10 nothing slips in the words, no SCRIPT ERROR; planted: a place that is not there opens nothing  [[] []]
```

**test_wild_scenic_stand** @ 4d04747b (rc=1, 1981 s)
```
FAIL ST4 chamois_stair by night  [23:00, 2.9 m short, '', 0 lights]
FAIL ST3 horse_poles in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 horse_poles after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2003, \"clear_head\": 1998, \"downs_claim\": 2000, \"fey_luck\": 1998, \"glass_chime\": 2002, \"light_feet\": 1996, \"patience\": 2004, \"quiet_dead\": 2004, \"small_wish\": 1999, \"warm_bones\": 2002, \"safe_passage\": 2004 }", "used": "[\"sc:acorn_bank|deposit\", \"sc:answering_hollow|call\", \"sc:bell_field|ring\", \"sc:chamois_stair|sit\", \"sc:dew_mirror|drink\", \"sc:down_moon|lime\", \"sc:echo_saw|stop\", \"sc:horse_poles|tie\", \"sc:hour_graves|wait\", \"sc:kings_picnic|eat\", \"sc:letter_trees|under\", \"sc:long_table|eat\", \"sc:petal_weir|ask\", \"sc:rose_window|stand\", \"sc:tuning_field|play\", \"wc:sc:acorn_bank:-950_-67|reveal\", \"wc:sc:answering_hollow:-956_695|reveal\", \"wc:sc:bell_field:895_-701|reveal\", \"wc:sc:dew_mirror:-392_163|reveal\", \"wc:sc:down_moon:-634_168|reveal\", \"wc:sc:echo_saw:-823_-188|reveal\", \"wc:sc:hour_graves:28_372|reveal\", \"wc:sc:kings_picnic:394_-115|reveal\", \"wc:sc:letter_trees:-665_-495|reveal\", \"wc:sc:long_table:-187_796|reveal\", \"wc:sc:petal_weir:-701_585|reveal\", \"wc:sc:rose_window:585_-68|reveal\", \"wc:sc:tuning_field:713_-61|reveal\"]", "place": "{ \"tended_until\": 2009 }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2003, \"clear_head\": 1998, \"downs_claim\": 2000, \"fey_luck\": 1998, \"glass_chime\": 2002, \"light_feet\": 1996, \"patience\": 2004, \"quiet_dead\": 2004, \"small_wish\": 1999, \"warm_bones\": 2002, \"safe_passage\": 2004 }", "used": "[]", "place": "{ \"tended_until\": 2009 }" }]
FAIL ST3 sky_drum in the saddle  [up false, rode to 2.9 m, down true, '']
FAIL ST5 sky_drum after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2003, \"clear_head\": 1998, \"downs_claim\": 2000, \"fey_luck\": 1998, \"glass_chime\": 2002, \"light_feet\": 1996, \"patience\": 2004, \"quiet_dead\": 2004, \"small_wish\": 1999, \"warm_bones\": 2002, \"safe_passage\": 2004, \"storm_sense\": 2006 }", "used": "[\"sc:sky_drum|question\", \"wc:sc:horse_poles:372_356|reveal\"]", "place": "{  }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2003, \"clear_head\": 1998, \"downs_claim\": 2000, \"fey_luck\": 1998, \"glass_chime\": 2002, \"light_feet\": 1996, \"patience\": 2004, \"quiet_dead\": 2004, \"small_wish\": 1999, \"warm_bones\": 2002, \"safe_passage\": 2004, \"storm_sense\": 2006 }", "used": "[]", "place": "{  }" }]
FAIL ST3 scarecrow_wedding in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 scarecrow_wedding after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2003, \"clear_head\": 1998, \"downs_claim\": 2000, \"fey_luck\": 1998, \"glass_chime\": 2002, \"light_feet\": 1996, \"patience\": 2004, \"quiet_dead\": 2004, \"small_wish\": 1999, \"warm_bones\": 2002, \"safe_passage\": 2004, \"storm_sense\": 2006, \"fair_meeting\": 2005 }", "used": "[\"sc:scarecrow_wedding|toast\", \"wc:sc:sky_drum:197_440|reveal\"]", "place": "{  }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2003, \"clear_head\": 1998, \"downs_claim\": 2000, \"fey_luck\": 1998, \"glass_chime\": 2002, \"light_feet\": 1996, \"patience\": 2004, \"quiet_dead\": 2004, \"small_wish\": 1999, \"warm_bones\": 2002, \"safe_passage\": 2004, \"storm_sense\": 2006, \"fair_meeting\": 2005 }", "used": "[]", "place": "{  }" }]
FAIL ST3 hay_cathedral in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 hay_cathedral after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2003, \"clear_head\": 1998, \"downs_claim\": 2000, \"fey_luck\": 1998, \"glass_chime\": 2002, \"light_feet\": 1996, \"patience\": 2004, \"quiet_dead\": 2004, \"small_wish\": 1999, \"warm_bones\": 2002, \"safe_passage\": 2004, \"storm_sense\": 2006, \"fair_meeting\": 2005 }", "used": "[\"sc:hay_cathedral|fork\", \"wc:sc:scarecrow_wedding:-356_-60|reveal\"]", "place": "{ \"tended_until\": 2012 }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2003, \"clear_head\": 1998, \"downs_claim\": 2000, \"fey_luck\": 1998, \"glass_chime\": 2002, \"light_feet\": 1996, \"patience\": 2004, \"quiet_dead\": 2004, \"small_wish\": 1999, \"warm_bones\": 2002, \"safe_passage\": 2004, \"storm_sense\": 2006, \"fair_meeting\": 2005 }", "used": "[]", "place": "{ \"tended_until\": 2012 }" }]
FAIL ST8 a horse gets up to three in four at the least  [["bell_field", "chamois_stair", "letter_trees", "rose_window", "tuning_field", "acorn_bank", "echo_saw"]]
PASS ST6 no SCRIPT ERROR; never through the floor  [0 [] falls 0]
... last lines:
  rode from (-71.0, -3.0, 913.9) to (-73.7, -3.2, 956.0), 3.0 m left, she refused {  }, now , blown false, speed 0.0
FAIL ST3 hay_cathedral in the saddle  [up false, rode to 2.8 m, down true, '']
    HITCH 1694 ms at d10 17:49 ()
    TOAST [d10 17:49] Journey saved.
FAIL ST5 hay_cathedral after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2003, \"clear_head\": 1998, \"downs_claim\": 2000, \"fey_luck\": 1998, \"glass_chime\": 2002, \"light_feet\": 1996, \"patience\": 2004, \"quiet_dead\": 2004, \"small_wish\": 1999, \"warm_bones\": 2002, \"safe_passage\": 2004, \"storm_sense\": 2006, \"fair_meeting\": 2005 }", "used": "[\"sc:hay_cathedral|fork\", \"wc:sc:scarecrow_wedding:-356_-60|reveal\"]", "place": "{ \"tended_until\": 2012 }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2003, \"clear_head\": 1998, \"downs_claim\": 2000, \"fey_luck\": 1998, \"glass_chime\": 2002, \"light_feet\": 1996, \"patience\": 2004, \"quiet_dead\": 2004, \"small_wish\": 1999, \"warm_bones\": 2002, \"safe_passage\": 2004, \"storm_sense\": 2006, \"fair_meeting\": 2005 }", "used": "[]", "place": "{ \"tended_until\": 2012 }" }]
PASS ST4 hay_cathedral by night  [23:00, 3.0 m short, '[@interact] Climb the ladder against the stack', 0 lights]
FAIL ST8 a horse gets up to three in four at the least  [["bell_field", "chamois_stair", "letter_trees", "rose_window", "tuning_field", "acorn_bank", "echo_saw"]]
PASS ST6 no SCRIPT ERROR; never through the floor  [0 [] falls 0]
  stand { "built": 49, "dropped": 47, "make_ms_max": 681.067, "set_ms_max": 8.904 }, wall 1934 s
test_wild_scenic_stand: 81/91 passed
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_onward_villages** @ 4d04747b (rc=-15, 1050 s)
```
FAIL VW12 today the roads are shut while the country is off; opened here by the developer's switch
FAIL VW1.a the road brings him to another town, in its own words  [Halafell (, rich) d1 16:58: ~]
FAIL VW2.a nobody of the home town stands there or is on the HUD  [met ["Orin Hartley", "Marta Quillfeather", "Maelis Pryor", "Vela Ashcombe", "Dain Holloway", "Tessa Merrow", "Wendel Marsh", "Harl Tenpenny", "Odile Vane", "Ser Aldric", "Torwald Reed", "Garren Pike", "Lyra Fenwick", "Watchman Jory Wick", "Rowan Ash", "Edyth Barrow", "Goodwife Berta Lowe", "Nell Barrow", "Kit Marsh", "waiting comp_bram", "waiting comp_alden", "waiting comp_vespera", "waiting comp_hilda", "waiting comp_torin", "[@interact] Tally, Factor Maelis Pryor\'s horse", "[@interact] Ask Hilda Brennick to join you", "[@interact] Talk to Edyth Barrow", "[@interact] Talk to Marta Quillfeather", "[@interact] Ask Ser Alden of Oakhaven to join you", "[@interact] Speak with Odo of Corefell", "[@interact] Talk to Dain Holloway", "[@interact] Talk to Kit Marsh", "[@interact] Talk to Tessa Merrow", "[@interact] Talk to Garren Pike", "[@interact] Talk to Nell Barrow", "[@interact] Ask Vespera the Cutpurse to join you", "[@interact] Talk to Torwald Reed", "[@interact] Talk to Maelis Pryor", "[@interact] Harrow\'s Stable", "[@interact] Talk with Maud", "[@interact] Talk to Harl Tenpenny", "[@interact] Talk to Vela Ashcombe", "[@interact] Talk to Orin Hartley", "[@interact] Crumb, Caravaner Tessa Merrow\'s horse", "[@interact] Ask Bram Ironheel to join you", "[@interact] Constance, Ser Aldric of Belorgard\'s horse", "[@interact] Alden\'s Cottage: Ser Alden of Oakhaven lives here", "[@interact] Ask Torin Fairley to join you", "[@interact] Talk to Watchman Jory Wick", "[@interact] Talk to Lyra Fenwick"] | there: Orin Hartley, Marta Quillfeather, Maelis Pryor, Vela Ashcombe, Dain Holloway, Tessa Merrow | 104 prompts | 'Halafell']
FAIL VW3.a the town's own  is met by the road, by keys  [? at (-9223372036854775808,-9223372036854775808) d1 17:25, HUD '', body at (0.0, 3.250586, 0.0)]
FAIL VW5 F5 and F9: the answer, the town and its people are as saved  [{ "met": false, "regard": 0, "trouble": "", "choice": "", "day": -1, "told": true, "done": 0 } | { "met": false, "regard": 0, "trouble": "", "choice": "", "day": -1, "told": true, "done": 0 }]
FAIL VW1.b the road brings him to another town, in its own words  [Beliawyn (, rich) d1 19:54: ~]
FAIL VW2.b nobody of the home town stands there or is on the HUD  [met ["Orin Hartley", "Marta Quillfeather", "Maelis Pryor", "Vela Ashcombe", "Dain Holloway", "Tessa Merrow", "Wendel Marsh", "Harl Tenpenny", "Odile Vane", "Ser Aldric", "Torwald Reed", "Garren Pike", "Lyra Fenwick", "Watchman Jory Wick", "Rowan Ash", "Edyth Barrow", "Goodwife Berta Lowe", "Nell Barrow", "Kit Marsh", "waiting comp_bram", "waiting comp_alden", "waiting comp_vespera", "waiting comp_hilda", "waiting comp_torin", "[@interact] Tally, Factor Maelis Pryor\'s horse", "[@interact] Ask Hilda Brennick to join you", "[@interact] Talk to Tessa Merrow", "[@interact] Talk to Orin Hartley", "[@interact] Talk to Wendel Marsh", "[@interact] Talk to Dain Holloway", "[@interact] Talk to Ser Aldric", "[@interact] Talk to Edyth Barrow", "[@interact] Talk to Marta Quillfeather", "[@interact] Ask Ser Alden of Oakhaven to join you", "[@interact] Speak with Odo of Corefell", "[@interact] Talk to Nell Barrow", "[@interact] Talk to Kit Marsh", "[@interact] Talk to Watchman Jory Wick", "[@interact] Ask Vespera the Cutpurse to join you", "[@interact] Talk to Lyra Fenwick", "[@interact] Harrow\'s Stable", "[@interact] Talk with Maud", "[@interact] Crumb, Caravaner Tessa Merrow\'s horse", "[@interact] Ask Bram Ironheel to join you", "[@interact] Constance, Ser Aldric of Belorgard\'s horse", "[@interact] Alden\'s Cottage: Ser Alden of Oakhaven lives here", "[@interact] Ask Torin Fairley to join you"] | there: Orin Hartley, Marta Quillfeather, Maelis Pryor, Vela Ashcombe, Dain Holloway, Tessa Merrow | 100 prompts | 'Beliawyn']
FAIL VW3.b the town's own  is met by the road, by keys  [? at (-9223372036854775808,-9223372036854775808) d1 20:21, HUD '', body at (0.0, 3.250586, 0.0)]
FAIL VW2d.b somebody of that town talks and speaks of that town, and Esc leaves the talk  [{ "who": "", "said": "", "shut": false }]
FAIL VW6 two towns: other people, other words  [<null> / <null>, shared ["Orin Hartley", "Marta Quillfeather", "Maelis Pryor", "Vela Ashcombe", "Dain Holloway", "Tessa Merrow", "Wendel Marsh", "Harl Tenpenny", "Odile Vane", "Ser Aldric", "Torwald Reed", "Garren Pike", "Lyra Fenwick", "Watchman Jory Wick", "Rowan Ash", "Edyth Barrow", "Goodwife Berta Lowe", "Nell Barrow", "Kit Marsh"] |  | ]
FAIL VW8 some days on the same person tells what came of it, once
SCRIPT ERROR: Invalid access to property or key of type 'String' on a base object of type 'Dictionary'.
```
