# Result 1229_184103_weapons_gt6 (complete, by GT6)
- branch: claude/prod-weapons-r29 @ 0e608064; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 6 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 6

taken by GT6: suites test_bow_in_play, test_orientation_live, test_overhaul_p6b_live_combat, test_sk_finesse, 18:41 UTC. **What is not named here is free.**

- **test_bow_in_play** on 0e608064: 11 of 13. BP3 "3 of 3 on him" (the row wants ten arrows, it seems, only three flew) and BP6 "throws the 2 he has, 9.27 s between two". The straw men's SCRIPT ERROR of f1a8040f is gone.
- **test_sk_finesse FIN4** is red in the same words on 86ae5988 and fed5ee5c (rows below); not from this branch.
- **test_orientation_live OQ11** is known: the test asks for the mount and for being mounted in one frame; red on 86ae5988 and fed5ee5c with the same values (RES_1229_153535_people_gt8), mended on claude/prod-motion-r29 31ea09ab.
- **test_overhaul_p6b_live_combat**: P6B-05 (the straw men) is green again on 0e608064; only P6B-03 is left (one SubViewport where none is asked).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_bow_in_play [--fixed-fps 60] | 0e608064 | **FAIL** rc=1 | 211 | 4.6 | 0 |
| test_orientation_live | 0e608064 | **FAIL** rc=1 | 251 | 5.7 | 0 |
| test_overhaul_p6b_live_combat | 0e608064 | **FAIL** rc=1 | 165 | 6.7 | 0 |
| test_sk_finesse | 0e608064 | **FAIL** rc=1 | 391 | 4.9 | 0 |
| test_sk_finesse (old_build) | 86ae5988 | **FAIL** rc=1 | 377 | 4.9 | 0 |
| test_sk_finesse (fed5) | fed5ee5c | **FAIL** rc=1 | 321 | 5.1 | 0 |

**test_bow_in_play [--fixed-fps 60]** @ 0e608064 (rc=1, 211 s)
```
  FAIL BP3: 30 m, full draws, the crosshair on his chest: 3 of 3 on him
  FAIL BP6: tapping for ten seconds he throws the 2 he has, 9.27 s between two at the least, breath down to 0
BOW IN PLAY: 13 checks, 2 failed
```

**test_orientation_live** @ 0e608064 (rc=1, 251 s)
```
  [FAIL] [OQ11] saddled, Bramble to the archway of the Hollowbone Barrow: the line ends; every step closed in the journal and pinned; 75 cp and three gifts -- [true, true, false, 97.6586837768555, "active", 50, ["orient.flagon_token", "orient.yard_whetstone"]]
```

**test_overhaul_p6b_live_combat** @ 0e608064 (rc=1, 165 s)
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
```

**test_sk_finesse** @ 0e608064 (rc=1, 391 s)
```
FAIL FIN4 planted fault (no riding perk): from 233 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
```

**test_sk_finesse (old_build)** @ 86ae5988 (rc=1, 377 s)
```
FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
```

**test_sk_finesse (fed5)** @ fed5ee5c (rc=1, 321 s)
```
FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
```
