# Result 0101_013203_t-player-flagon-p4_gt4 (part, 02:24 UTC, 3 to come)
- branch: claude/cloud-t-as-player-p4; run on 3260f088; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 3 pass, 2 not green; SCRIPT ERROR 0

**FREE for any runner, given back by GT4 at 02:08 UTC, not begun: test_inn_purse, test_inn_town, test_n_own_bar.** I go on with the others from the top. Whoever takes one: name it on a page of your own.

**test_flagon_door on 3260f088: 12 of 13, FD01 red.** The opening is there (hedge_witch, kin, wendel_marsh, and its hook), but the first line of Wendel, his mother's kin, is a stranger's greeting ("Who's this, then? Not from round here, by the look") of kind `greet`, where the row wants `personal_tie`. **With REALM_TEST_AS_BEFORE=1 it is the same: 12 of 13, FD01 red with the same greeting. So the hall is not the cause.**

By the code FD01 is not the hall's doing: since 6bb5f6e359 (X, 31 December, "his past has one person and one sum") `ValleyOpening` marks the tie's line as said already when the journey itself names the partner, "TownKin has their words" (valley_opening.gd:90). The row asks the dialogue service and `enrich` directly, where TownKin does not speak, so it gets the plain greeting. The run as before agrees with that. To mend it, the row should open the talk as a player does (ValleyTalk) and look for TownKin's line there.

test_killing_in_the_hall is green in the new hall (1483 s).

From 02:25 UTC on the newer eb1142ca (the bed at the bar's end): test_flagon_night_counts, test_martas_room. The last column says the commit.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_flagon_door | - | RED (exit 1) | 212 | 5.9 | 0 | - | 3260f088 |
| test_killing_in_the_hall | - | PASS | 1483 | 5.2 | 0 | - | 3260f088 |
| test_flagon_door (as before) | - | RED (exit 1) | 200 | 5.9 | 0 | - | 3260f088 |
| test_flagon_own_hall | - | PASS | 344 | 4.7 | 0 | - | 3260f088 |
| test_flagon_upper | - | PASS | 119 | 3.8 | 0 | - | 3260f088 |

test_flagon_door, the failing lines:
```
  [FAIL] [FD01] Opening.apply runs for the player in the valley session with the wizard's background -- preset=hedge_witch tie=kin partner=wendel_marsh hook="Wendel is your mother's kin. You have not seen each other since you were small." first line(greet)="Who's this, then? Not from round here, by the look. Not that the young"
SLICE_WS2_FLAGON_DOOR_SUMMARY: passed=12 failed=1 total=13
```

test_flagon_door (as before), the failing lines:
```
  [FAIL] [FD01] Opening.apply runs for the player in the valley session with the wizard's background -- preset=hedge_witch tie=kin partner=wendel_marsh hook="Wendel is your mother's kin. You have not seen each other since you were small." first line(greet)="Who's this, then? Not from round here, by the look. Not that the young"
SLICE_WS2_FLAGON_DOOR_SUMMARY: passed=12 failed=1 total=13
```

To come: test_flagon_look, test_flagon_night_counts, test_martas_room
