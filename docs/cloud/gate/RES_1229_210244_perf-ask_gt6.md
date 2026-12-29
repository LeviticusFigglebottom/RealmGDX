# Result 1229_210244_perf-ask_gt6 (complete, by GT6)
- branch: claude/prod-perf-r29 @ 4e7fda67; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **8 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 6

taken by GT6: suites test_every_script_loads, test_key_as_told, test_key_as_told_country, test_valley_interact_pick, test_interact_pick, test_z_e_rule, test_pad_pages, test_n_cards_e2e, 21:03 UTC. **What is not named here is free.**

- **test_pad_pages**: see the rows old_build and fed5: red there as well.
- **test_key_as_told KT11** is this branch's own new row (the older suite is green on 86ae5988): nothing differs (112 stands), but its planted fault, a piece left out, is not seen: "planted 0".

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 4e7fda67 | pass | 134 | 3.4 | 0 |
| test_key_as_told | 4e7fda67 | **FAIL** rc=1 | 261 | 5.0 | 0 |
| test_key_as_told_country | 4e7fda67 | pass | 257 | 5.6 | 0 |
| test_valley_interact_pick | 4e7fda67 | pass | 135 | 4.5 | 0 |
| test_interact_pick | 4e7fda67 | pass | 2 | 0.0 | 0 |
| test_z_e_rule | 4e7fda67 | pass | 343 | 4.9 | 0 |
| test_pad_pages | 4e7fda67 | **FAIL** rc=1 | 157 | 4.4 | 0 |
| test_n_cards_e2e | 4e7fda67 | pass | 138 | 4.5 | 0 |
| test_pad_pages (old_build) | 86ae5988 | **FAIL** rc=1 | 122 | 4.5 | 0 |
| test_pad_pages (fed5) | fed5ee5c | **FAIL** rc=1 | 125 | 4.4 | 0 |
| test_key_as_told (old_build) | 86ae5988 | pass | 255 | 4.9 | 0 |
| test_key_as_told (fed5) | fed5ee5c | pass | 245 | 4.9 | 0 |

**test_key_as_told** @ 4e7fda67 (rc=1, 261 s)
```
  [FAIL] [KT11] asked a piece a frame he reads what he reads asked all at once, and a piece left out is seen  [112 stands, 53 with words, pieces { 5: 112 }, differ []; planted 0]
```

**test_pad_pages** @ 4e7fda67 (rc=1, 157 s)
```
CHECK FAIL shut shops: the first open choice is a theft on 0 cards, and none starts the pad on it []
CHECK FAIL notice board: A takes the focused notice into the journal story:petition
TEST pad_pages FAIL (89 checks, 2 failed)
```

**test_pad_pages (old_build)** @ 86ae5988 (rc=1, 122 s)
```
CHECK FAIL shut shops: the first open choice is a theft on 0 cards, and none starts the pad on it []
CHECK FAIL notice board: A takes the focused notice into the journal story:petition
TEST pad_pages FAIL (89 checks, 2 failed)
```

**test_pad_pages (fed5)** @ fed5ee5c (rc=1, 125 s)
```
CHECK FAIL shut shops: the first open choice is a theft on 0 cards, and none starts the pad on it []
CHECK FAIL notice board: A takes the focused notice into the journal story:petition
TEST pad_pages FAIL (89 checks, 2 failed)
```
