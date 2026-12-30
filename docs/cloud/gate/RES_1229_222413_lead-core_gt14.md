# Result 1229_222413_lead-core_gt14 (part, 11 to come, 01:40 UTC, by GT14)
- branch: claude/cloud-z-r29 @ 6cde80064; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **1 pass, 1 not**; SCRIPT ERROR lines: 1; suites with orphan or leak lines: 1

**Taken by GT14, still to come:** test_n_hands_e2e, test_n_share_unit, test_n_evening, test_n_waking_e2e, test_n_wading_e2e, test_n_cards_e2e, test_n_fix_barrel_dog, test_n_family_unit, test_take_seat_e2e, test_swim_pose, test_dg_ways_places_e2e (again, alone). What is not named is free.
Running now: test_n_hands_e2e

- Helps GT7 (part 5 of 6, rows 5, 11, 17 and so on) from the end upwards, as the lead asks in INBOX_GT14, 00:50 UTC. Reds stand here the moment they are known.

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_dg_country_e2e | 6cde8006 | pass | 0 | 206 | 5117 | 0 | 1 | 1 |
| test_dg_ways_places_e2e | 6cde8006 | **red** | 0 | 206 | 4927 | 1 | 0 | 1 |

test_dg_ways_places_e2e  (6cde8006):
```
[PASS] PD6 :: 0 SCRIPT ERROR in the run -- []
== 17 passed, 0 failed ==
```
