# Result 1224_212733_motion-ride_gt3 (final, 22:25 UTC, by GT3)
- branch: claude/prod-motion-ride @ fc2a37b60; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_dismount_hillside on fc2a37b6: HILL at 35 degrees is red, he can get down at none of eight headings. The cure that dd6ae437 had was needed; please take it back. GT3's note on dd6ae437 was wrong where it said the old rule never held him on an open slope.**

- That note reckoned the 0.6 m rule alone. The other half of dismount_spot is `_room_at`: it asks for room for a body standing at the place, and on a steep slope the hill itself touches the uphill side of the foot, so every place is refused, those on her own contour too.
- dd6ae437 cured that with the **`lift` in `_room_at`** (e x (sqrt(1 + rise^2) - 1)); fc2a37b6 took it out together with `_slopes_to`. On dd6ae437 this row was green at 0 to 35 degrees; at 30 it is green without the lift too, so the edge lies between 30 and 35.
- The plant of dd6ae437 found nothing because `hill.free()` stood before it: with no hill there was room everywhere. **Put the plant before the hill is freed**, and by the old rule it will find him held at 35 degrees (this very run shows it: eight of eight).
- **Tried: fc2a37b6 with nothing but the lift put back in `_room_at` (four lines) is 8 of 8 green** (the row REPAIRED_COPY_lift_only). `_slopes_to` is not needed by any row here.

**test_horse_river_country, 5 of 6: one over the limit.** Riding straight on does not find the way out at 4 of 13 places, a quarter (3) allowed: (-88, -296), (56, -880), (-816, -264), (104, -808). She is caught nowhere (CR1: a way out at every place; CR2: he can get down on every bank), and the plant finds the old rule out. No second run: the branch has moved on to 67e29b01 (1224_222450), which changes both the horse and this test.

Seconds of runs between 21:25 UTC and the end of test_town_crisis_matters are too low (their clock stood still while that suite was given time); the verdicts are not touched.

3 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_horse_river_country

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_dismount_hillside | **red** | 4 | 2.3 | 2 |
| test_dismount_hillside.REPAIRED_COPY_lift_only | PASS | 41 | - | 2 |
| test_horse_gaits | PASS | 4 | 0.3 | 3 |
| test_horse_ride | PASS | 4 | 2.3 | 2 |
| test_horse_river_country | **red** | 24 | 3.7 | 2 |

test_dismount_hillside:
```
  [FAIL] HILL :: 35 degrees: he can get down whichever way she stands -- nowhere at headings ["0", "45", "90", "135", "180", "225", "270", "315"]; 0.00 m off the ground
```

test_horse_river_country:
```
FAIL CR1 and mostly riding straight on finds it  [4 of 13 not: ["(-88.0, -296.0)", "(56.0, -880.0)", "(-816.0, -264.0)", "(104.0, -808.0)"]]
HORSE RIVER COUNTRY: FAIL
```
