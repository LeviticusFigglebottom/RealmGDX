# Result 0101_002124_quests-ww_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-quests-motion-trial1-p4 @ b7d2a676; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 00:27 UTC: test_dismount_hillside, test_getting_down, test_horse_ride, test_hurt_on_the_way, test_ride_smooth.** What is not named here is free.

**test_hurt_on_the_way, HU4 twice: the older test against the new words** ("You are well again. Find Wilkin ..." is the line this lane added). On the newer 2f035b29 (quests-yb) both rows are green already; nothing to do but to join the newer head. test_dismount_hillside, test_getting_down and test_horse_ride are green with MOTION joined.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_dismount_hillside | b7d2a676 | pass | 32 | 3.3 | 0 |
| test_getting_down | b7d2a676 | pass | 100 | 4.8 | 0 |
| test_horse_ride | b7d2a676 | pass | 40 | 3.3 | 0 |
| test_hurt_on_the_way | b7d2a676 | **FAIL** rc=1 | 148 | 4.8 | 0 |
| test_ride_smooth | b7d2a676 | pass | 38 | 3.4 | 0 |

**test_hurt_on_the_way** @ b7d2a676 (rc=1, 148 s)
```
  [FAIL] HU4 sound, at 'Find Wilkin in Hollowbone Barrow.' he is sent on -- You are well again. Find Wilkin in Hollowbone Barrow.
  [FAIL] HU4 mended, the aim is the line's own -- You are well again. Find Wilkin in Hollowbone Barrow.
```
