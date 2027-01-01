# Result 0101_010501_t-chance-b-p4_gt3 (FINAL, 07:53 UTC, by GT3)
- branch: claude/cloud-t-chance-p4 @ 1da52b0de; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**GT3 has this list, on 1da52b0de3.** Green: test_z_first_hour, test_delve_e2e, test_stairs_walked, test_vault_way_up, test_vault_crypt_walk. test_life_curfew. **FINAL.**

**test_defeat_frame: DF1b alone is red, and it is a row that goes by chance still:** the two worlds it compares are the same but for `PLYR/0/road_life`, where in one run he had heard somebody of the road (`met: c7001994:heard`) and in the other not. So whether a wayfarer comes within hearing in those frames decides the row. Green at GT3 on f20781d58c an hour before (the test as it was). **Green the second time here (test_defeat_frame.again).**
```
FAIL DF1b and the same save, section by section  [PLYR/0/road_life, PLYR/0/road_life, PLYR/0/road_life  PLYR/0/road_life: {"dangers":[],"fled":{},"met":{},"schema_version":1} / {"dangers":[],"fled":{},"met":{"c7001994:heard":{"bought":{},"did":[],"first":2875142,"fro | PLYR/0/road_life: {"dangers":[],"fled":{},"met":{},"schema_version":1} / {"dangers":[],"fled":{},"met":{"c7001994:heard":{"bought":{},"did":[],"first":2875142,"fro | PLYR/0/road_life: {"dangers":[],"fled":{},"met":{},"schema_version":1} / {"dangers":[],"fled":{},"met":{"c7001994:heard":{"bought":{},"did":[],"first":2875142,"fro]
```

**test_life_regard did not end: cut by the guard at 2700 s, with seven rows red by then.** They are known from GT7 (0101_054239, 0101_063127) and GT6: RG3, RG3b, RG7 and RG8 as there, nobody asks the Warden for anything; GT7 had the three of RG7 to RG9 green on plain fab4e31a8, and RG3 and RG7 red on Z's tip. So they do not come with this branch.
```
FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: You again. I put less on the scale with my thumb for people I know. | brannoc: They say you did right by us. I'd sooner hear it from you, but I'll take it.]
FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
FAIL RG5 the Flagon keeps a Warden's room at half, and says so at the door  [7, was 7; A room for the night is 7 copper. You will sleep until first light (07:00).]
FAIL RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: Back again? Good. We were running short of useful people. | { "guard": "NOT OF THE POOL: You\'re no trouble. I keep a list, and you\'re not on it.", "trader": "NOT OF THE POOL: Someone spoke well of you at this very counter. I didn\'t argue." } | brannoc: I know that face now. It took Belorgard a while, but it gets there. | sour harl_tenpenny: Is this going to take long?]
FAIL RG6 passing people, a word for the Warden through the bark gate
FAIL RG7 a guard asks the Warden for a shift; a no costs his good opinion  [: Evening, morning, whatever it is. You're one who turns up. | 0 -> 0]
FAIL RG8 a promise to the watch: in the journal, broken by two idle nights, whole again after F9, kept by a shift  [, then  (0 -> 0), after F9 false, then  (0)]
```

7 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_delve_e2e, test_life_curfew, test_z_first_hour

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_defeat_frame | **red** | 234 | 5.1 | 1 |
| test_defeat_frame.again | PASS | 223 | 5.1 | 1 |
| test_delve_e2e | PASS | 213 | 6.2 | 1 |
| test_life_curfew | PASS | 333 | 5.1 | 1 |
| test_life_regard | **guard** | 2700 | 5.1 | 1 |
| test_stairs_walked | PASS | 325 | 6.7 | 1 |
| test_vault_crypt_walk | PASS | 89 | 5.4 | 1 |
| test_vault_way_up | PASS | 175 | 5.3 | 1 |
| test_z_first_hour | PASS | 168 | 5.0 | 1 |

test_defeat_frame:
```
FAIL DF1b and the same save, section by section  [PLYR/0/road_life, PLYR/0/road_life, PLYR/0/road_life  PLYR/0/road_life: {"dangers":[],"fled":{},"met":{},"schema_version":1} / {"dangers":[],"fled":{},"met":{"c7001994:heard":{"bought":{},"did":[],"first":2875142,"fro | PLYR/0/road_life: {"dangers":[],"fled":{},"met":{},"schema_version":1} / {"dangers":[],"fled":{},"met":{"c7001994:heard":{"bought"
```

test_life_regard:
```
FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: You again. I put less on the scale with my thumb for people I know. | brannoc: They say you did right by us. I'd sooner hear it from you, but I'll take it.]
FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
FAIL RG5 the Flagon keeps a Warden's room at half, and says so at the door  [7, was 7; A room for the night is 7 copper. You will sleep until first light (07:00).]
FAIL RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: Back again? Good. We were running short of useful people. | { "guard": "NOT OF THE POOL: You\'re no trouble. I keep a list, and you\'re not on it.", "trader": "NOT OF THE POOL: Someone spoke well of you at this very counter. I didn\'t argue." } | brannoc: I know that face now. It took B
FAIL RG6 passing people, a word for the Warden through the bark gate
FAIL RG7 a guard asks the Warden for a shift; a no costs his good opinion  [: Evening, morning, whatever it is. You're one who turns up. | 0 -> 0]
FAIL RG8 a promise to the watch: in the journal, broken by two idle nights, whole again after F9, kept by a shift  [, then  (0 -> 0), after F9 false, then  (0)]
```
