# Result 1224_233500_switch-wild_gt10 (part, 6 to come, by GT10)
- branch: claude/cloud-t-switch @ d7bfed25; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **11 pass, 6 red, 6 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 15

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
| test_onward_journey | 4d04747b | pass | 552 | 4.2 | 0 |
| test_villains_journey | 4d04747b | pass | 293 | 4.1 | 0 |
| test_place_troubles_journey | 4d04747b | pass | 450 | 4.8 | 0 |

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
