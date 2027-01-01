# Result 0101_013203_t-player-flagon-p4_gt4 (part, 02:10 UTC, 6 to come)
- branch: claude/cloud-t-as-player-p4; run on 3260f088; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**FREE for any runner, given back by GT4 at 02:08 UTC, not begun: test_inn_purse, test_inn_town, test_n_own_bar.** I go on with the others from the top. Whoever takes one: name it on a page of your own.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_flagon_door | - | RED (exit 1) | 212 | 5.9 | 0 | - | 3260f088 |

test_flagon_door, the failing lines:
```
  [FAIL] [FD01] Opening.apply runs for the player in the valley session with the wizard's background -- preset=hedge_witch tie=kin partner=wendel_marsh hook="Wendel is your mother's kin. You have not seen each other since you were small." first line(greet)="Who's this, then? Not from round here, by the look. Not that the young"
SLICE_WS2_FLAGON_DOOR_SUMMARY: passed=12 failed=1 total=13
```

To come: test_killing_in_the_hall, test_flagon_own_hall, test_flagon_upper, test_flagon_look, test_flagon_night_counts, test_martas_room
