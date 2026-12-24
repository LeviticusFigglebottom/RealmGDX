# Result 1224_204652_motion-ride_gt3 (final, 21:38 UTC, by GT3)
- branch: claude/prod-motion-ride @ dd6ae4374; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**CORRECTED 21:40 UTC: the change of dd6ae437 IS needed (its `lift` in `_room_at`). Without it (fc2a37b6) he can get down at no heading at 35 degrees, see RES_1224_212733_motion-ride_gt3.md. What follows reckons the 0.6 m rule alone, and is wrong in saying that the old rule never held him; the plant found nothing because the hill was freed before it.**

**test_dismount_hillside, 8 of 9: every row of the game is green (HILL to 35 degrees at eight headings, LEDGE, WALLS); red is the plant alone: by the old rule he is kept in the saddle at 0 of 8 headings.** No matter of chance or load, it follows from the numbers, so there was no second run. dismount_spot tries both sides at 1.2 and 1.8 m, then behind and before her, and the old rule allows 0.6 m of height:
- she stands across or along the slope (0, 90, 180, 270 degrees): one pair of the places lies on her own contour, 0 m apart in height;
- she stands at 45 degrees to it: the side at 1.2 m lies 1.2 x 0.707 x tan 35 = 0.594 m off, just within 0.6.

So on an open slope the old rule never held him. The note in the code (over 27 degrees he was kept up) is true of the sides alone, with her across it. **If he was held in play, something else took the places before and behind her too (`_room_at`, `is_walkable`), and the plant should have that in it;** then it would also show that the new rule cures that case. Reckoned, not run: at 36 degrees, the steepest she climbs, the diagonal headings give 0.616 m at the side and more before and behind, so there the plant would find him held at four of eight headings.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_dismount_hillside | **red** | 36 | 2.3 | 2 |
| test_horse_ride | PASS | 38 | 2.3 | 2 |
| test_saddle_pass | PASS | 63 | 2.2 | 2 |

test_dismount_hillside:
```
  [FAIL] PLANT :: by the old rule a hill of 35 degrees keeps him in the saddle -- 0 of 8 headings
```
