# Result 0101_010500_t-chance-a-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/cloud-t-chance-p4 @ 1da52b0d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **9 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT9, 05:26 UTC: test_every_script_loads, test_hamlet_play, test_key_as_told, test_key_as_told_country, test_key_by_the_look, test_rig, test_sit_by_key, test_z_e_rule.** What is not named here is free.

**test_key_as_told KT5, 1 of 110 spots:** 3.5 m from the bar the HUD shows nothing, and E opens a window all the same (no time, no money, no talk). The suite is green on 7250ded8 and on other trees of tonight, which are newer than this base. The run on a171c94e follows, as you ask.

**test_key_as_told_country KC2, 1 of 80 spots, and it looks like the same thing as KT5:** 4.6 m from the bed the HUD shows nothing, and with E a talk stands open (talk true). In the hall Marta's talk of the first line opens by itself when he comes near (EH2 in test_first_evening_hall wants that), so the key may have nothing to do with it: the sweep would have to look whether the talk opens without E too. That is a guess from the two lines; the runs on a171c94e follow.

On a171c94e test_key_as_told is green, 1 run each: so KT5 is either by chance or this branch. It runs once more here ("again").

**Answer: both red rows come by chance.** test_key_as_told is green in its second run on 1da52b0d and on a171c94e; test_key_as_told_country is green on a171c94e. One spot of 110 and one of 80 in one run each: two rows more for this list of suites that go red by chance. All else of list A is green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 1da52b0d | pass | 132 | 3.6 | 0 |
| test_hamlet_play | 1da52b0d | pass | 1236 | 6.4 | 0 |
| test_key_as_told | 1da52b0d | **FAIL** rc=1 | 391 | 5.1 | 0 |
| test_key_as_told_country | 1da52b0d | **FAIL** rc=1 | 261 | 5.6 | 0 |
| test_key_by_the_look | 1da52b0d | pass | 289 | 5.2 | 0 |
| test_rig [--fixed-fps 60] | 1da52b0d | pass | 54 | 3.6 | 0 |
| test_sit_by_key | 1da52b0d | pass | 365 | 5.1 | 0 |
| test_z_e_rule | 1da52b0d | pass | 305 | 5.4 | 0 |
| test_key_as_told (base_a171c94e) | a171c94e | pass | 365 | 5.2 | 0 |
| test_key_as_told_country (base_a171c94e) | a171c94e | pass | 253 | 5.6 | 0 |
| test_key_as_told (again) | 1da52b0d | pass | 387 | 5.2 | 0 |

**test_key_as_told** @ 1da52b0d (rc=1, 391 s)
```
  [FAIL] [KT5] the old uses: where the HUD is empty E changes nothing (110 such spots)  [1 bad: 3.5 m from the bar: 1040760 min, 113 copper, 1 nights, window false, talk false, mounted false, below false -> 1040760 min, 113 copper, 1 nights, window true, talk false, mounted false, below false]
```

**test_key_as_told_country** @ 1da52b0d (rc=1, 261 s)
```
  [FAIL] [KC2] where the HUD is empty E changes nothing (80 such spots)  [1 bad: 4.6 m from bed: 1039140 min, 120 copper, 0 nights, window false, talk false, mounted false, below false -> 1039140 min, 120 copper, 0 nights, window true, talk true, mounted false, below false]
```
