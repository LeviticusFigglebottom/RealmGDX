# Result 1223_143221_weapons-slopes8 (final)
- branch: claude/prod-slopes-keep @ bd0264cb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 3 pass, 1 red; SCRIPT ERROR 0

**test_home_land is green on bd0264cb: an old journey keeps its own ground and its 35 houses, saved again too.** The six rows that were red on 9037f89c and batch 3 (1223_113127_lead-batch3a) are all green. test_kept_ground and test_valley_ground are green as well; test_another_ground has one red row left, four places of 10487.

**test_another_ground on bd0264cb: 4 places differ now, 369 on 5f029402.** The four, as printed:
```
     /FlagonDoor~1/FlagonLamp~1/OmniLight3D~1:here  (-23.0, 7.3125, -16.9925), by itself (0.0, 0.0, 0.0)
     /ValleyCompanionLife~1/Waiting_0_comp_bram~1._was_at  (28.0, 2.851019, 11.0), by itself (28.0, 2.75, 11.0)
     /ValleyCompanionLife~1/Waiting_0_comp_hilda~1._was_at  (-29.0, 2.890368, -16.8125), by itself (-29.0, 3.0, -16.8125)
     /ValleyCompanionLife~1/Waiting_0_comp_maren~1._was_at  (13.5, 3.08425, -21.0), by itself (13.5, 3.0, -21.0)
```
- Three are waiting companions (bram, hilda, maren): `_was_at` is 0.08 to 0.11 m off in height between the two openings, bram and maren higher and hilda lower than by themselves.
- The fourth is the Flagon's lamp light: its place is right inside the running journey and (0, 0, 0) in the journey opened *by itself*, so there the light was not yet set when the test looked; that is the comparison opening, not the case under test.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_another_ground | - | RED (exit 1) | 365 | 3.7 | 0 | 610 | bd0264cb |
| test_kept_ground | - | PASS | 278 | 3.6 | 0 | 366 | bd0264cb |
| test_valley_ground | - | PASS | 152 | 2.1 | 0 | - | bd0264cb |
| test_home_land | - | PASS | 1167 | 3.9 | 0 | 2562 | bd0264cb |

test_another_ground, the failing lines:
```
FAIL and the same when it is opened inside another journey: 4 differ
SUMMARY 1 FAILED
```
