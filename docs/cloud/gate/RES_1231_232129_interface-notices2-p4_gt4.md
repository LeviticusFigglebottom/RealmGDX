# Result 1231_232129_interface-notices2-p4_gt4 (FINAL)
- branch: claude/prod-interface-p4; run on cce2f211; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 0

**test_awareness_eye on cce2f211: 15 of 17, two reds, both read from the code, not tried:**
- **AE6 "after it, the deed's own witnesses":** since 56c21c6b98 ("one event, one notice") valley_awareness.gd empties the eye's line when the deed's notice names who saw it. The row (test line 231) still asks the eye for that name: there were two witnesses, the eye said ''. The lane's own change; the row wants to read the notice, or set `planted_says_it_too`.
- **"no script error":** 357 times "Rect2 size is negative", valley_hud.gd:1043, `Rect2(Vector2.ZERO, room).grow(-20.0).has_point(pt)`: here the HUD's root is smaller than 40 px (a headless window), so the rect turns inside out. New with `_said_over`. It will redden every suite that counts engine errors; a `room.x > 40.0 and room.y > 40.0` before it, or `.abs()`, would do.

test_z_one_on_the_way: not run on cce2f211; its two reds are explained in RES_0101_032503_t-player5-whole-p4_gt4 (the suite's, since the new first evening).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_task_card_live | - | PASS | 272 | 4.5 | 0 | - | cce2f211 |
| test_free_goal | - | PASS | 561 | 5.8 | 0 | 2 | cce2f211 |
| test_awareness_eye | - | RED (exit 2) | 216 | 4.6 | 0 | - | cce2f211 |
| test_valley_crime_chain | - | PASS | 57 | 3.2 | 0 | - | cce2f211 |

test_awareness_eye, the failing lines:
```
  [FAIL] [AE6] after it, the deed's own witnesses  ['' [72057594037927945, 72057594037927946]]
  [FAIL] [ERR] no script error  [["rect2.h:189 has_point Rect2 size is negative, this is not supported. Use Rect2.abs() to get a Rect2 with a positive size. ", "rect2.h:189 has_point Rect2 size is negative, this is not supported. Use Rect2.abs() to get a Rect2 with a positive size. ", "rect2.h:189 has_point Rect2 size is negative, this is not supported. Use Rect2.abs() to get a Rect2 with a positive size. "]]
```
