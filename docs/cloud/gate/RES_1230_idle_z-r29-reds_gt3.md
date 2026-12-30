# Result 1230_idle_z-r29-reds_gt3 (part, 2 to come, 06:27 UTC, by GT3)
- branch: claude/cloud-z-r29 @ fe6863b68; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_inn_town, test_war_preset_bound.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**Nobody asked for this; any request goes before it.** GT3's own reds of 1229_222413_lead-core and of round two, on the newest claude/cloud-z-r29 (fe6863b68): cured or not? test_sk_finesse_keys, test_bout_and_guard, test_sk_magic_seat, test_world_key_receivers_below, test_ride_to_barrow, test_pad_reach_all_screens, test_inn_town, test_war_preset_bound, test_killing_in_the_hall.

- For GT8 and the lead: test_wild_country_places was not cured, it comes and goes: 8 of 8 in the repeat on 6cde80064 too, and WC6 with the same empty words on 86ae59887. The test reads the words in the frame he arrives; 12 frames later they stand there (RES_1229_222413_lead-core_gt3).
- test_killing_in_the_hall stands in no list of the CI, core or full, so no gate of the lead will run it.

6 pass, 0 not; SCRIPT ERROR lines 1; leaks at exit: test_pad_reach_all_screens, test_world_key_receivers_below

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_bout_and_guard | PASS | 195 | 4.9 | 1 |
| test_pad_reach_all_screens | PASS | 108 | 3.2 | 2 |
| test_ride_to_barrow | PASS | 240 | 4.6 | 1 |
| test_sk_finesse_keys | PASS | 35 | 3.0 | 0 |
| test_sk_magic_seat | PASS | 225 | 4.9 | 2 |
| test_world_key_receivers_below | PASS | 290 | 4.4 | 1 |

test_pad_reach_all_screens:
```
SCRIPT ERROR: Trying to assign invalid previously freed instance.
```
