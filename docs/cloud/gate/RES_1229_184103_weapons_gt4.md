# Result 1229_184103_weapons_gt4 (final)
- branch: claude/prod-weapons-r29; run on 0e608064; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 4 not green; SCRIPT ERROR 0

**The straw men can be struck again:** test_orientation_live has no SCRIPT ERROR on 0e608064, and OQ08 to OQ10 are green (seven rows red on e642390a, one here).
**OQ11 (Bramble to the barrow's archway) is the test's, proved:** with motion's file of this test (31ea09ab), which waits until he is in the saddle, this code is green, 19 of 19 (row below). Take that file and the suite is green here.

**test_overhaul_p6b_live_combat, 9 of 10:** P6B-05 is green again, no SCRIPT ERROR. P6B-03 (one SubViewport where none is wanted) is the old red: the same on 86ae59887d.

**test_bow_in_play, 11 of 13:** the same two rows with the same figures as GT6 on this sha; GT3 has the reason on 3e13fad3 (RES_1229_185055_weapons_gt3): at 30 m all three shots hit, but he looses three where the row wants four.

**test_sk_finesse, 11 of 12: FIN4 is an old red**, in the same words on 86ae59887d (GT7, RES_1229_181704_weapons_gt7). So on 0e608064 nothing of my four suites is the branch's own fault but the two rows of the bow's new suite.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_orientation_live | - | RED (exit 1) | 595 | 5.4 | 0 | - | 0e608064 |
| test_orientation_live, motion's file (31ea09ab) on this code | - | PASS | 406 | 5.5 | 0 | - | 0e608064 |
| test_overhaul_p6b_live_combat | --fixed-fps 60 | RED (exit 1) | 243 | 6.5 | 0 | - | 0e608064 |
| test_bow_in_play | --fixed-fps 60 | RED (exit 1) | 257 | 4.2 | 0 | - | 0e608064 |
| test_sk_finesse | - | RED (exit 1) | 499 | 4.7 | 0 | - | 0e608064 |

test_orientation_live, the failing lines:
```
  [FAIL] [OQ11] saddled, Bramble to the archway of the Hollowbone Barrow: the line ends; every step closed in the journal and pinned; 75 cp and three gifts -- [true, true, false, 98.1034469604492, "active", 50, ["orient.flagon_token", "orient.yard_whetstone"]]
```

test_overhaul_p6b_live_combat, the failing lines:
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
PHASE6B_LIVE_COMBAT_SUMMARY: passed=9 failed=1 total=10
```

test_bow_in_play, the failing lines:
```
  FAIL BP3: 30 m, full draws, the crosshair on his chest: 3 of 3 on him
  FAIL BP6: tapping for ten seconds he throws the 2 he has, 9.27 s between two at the least, breath down to 0
```

test_sk_finesse, the failing lines:
```
FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
SK FINESSE: 11/12 passed
```
