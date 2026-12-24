# Result 1224_233500_switch-wild_gt10 (part, 10 to come, by GT10)
- branch: claude/cloud-t-switch @ d7bfed25; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 10 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**Taken by GT10, 23:27 UTC: test_wild_director, test_wild_encounters_journey, test_wild_evenings_journey, test_wild_evenings_journey_2, test_wild_evenings_journey_3, test_toll_takers_strike, test_wild_hunt_journey, test_wild_places_journey, test_wild_places_reach, test_wild_places_change, test_valley_memory_data, test_valley_memory_journey.** What is not named here is free (ten suites). REALM_REGION is unset; a red row runs once more with REALM_REGION=0 (tag in its name).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wild_director | d7bfed25 | pass | 38 | 2.6 | 0 |
| test_wild_encounters_journey | d7bfed25 | pass | 317 | 3.9 | 0 |
| test_wild_evenings_journey | d7bfed25 | **CUT at 1631 s** | 1631 | 4.4 | 0 |
| test_wild_evenings_journey_3 | d7bfed25 | **FAIL** rc=1 | 1317 | 4.4 | 0 |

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
... last lines:
ValleyWorld arrival: a plant stands at (357.27, 30.95, 373.99); set down beside it at (356.90, 30.89, 374.64)
    HITCH 9649 ms at d1 18:30 ()
    TOAST [d1 18:30] Found: The bank of acorns
    TOAST [d1 18:51] From up here you can see far across the valley.
    TOAST [d1 18:51] You walk with them a mile. Their leader says: They passed two farms with no smoke and no dogs. They did not stop to ask.
  LATER ["You walk with them a mile. Their leader says: They passed two farms with no smoke and no dogs. They did not stop to ask.", "You walk with them a mile. Their leader says: They passed two farms with no smoke and no dogs. They did not stop to ask."]
FAIL EJ5 dark_age: the next people met tell of 'evening_ember', once, also over F5 and F9  [["You walk with them a mile. Their leader says: They passed two farms with no smoke and no d", "You walk with them a mile. Their leader says: They passed two farms with no smoke and no d"]]
PASS EJ6 dark_age: no SCRIPT ERROR  [[]]
walk: keys 51, step 8, tp 0; 639 s
test_wild_evenings_journey (old_empire,dark_age, seed 11): 14/20 passed
WARNING: 2829 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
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
