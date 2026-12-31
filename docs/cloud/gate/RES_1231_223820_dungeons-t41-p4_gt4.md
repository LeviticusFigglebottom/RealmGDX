# Result 1231_223820_dungeons-t41-p4_gt4 (FINAL)
- branch: claude/prod-dungeons-p4; run on 53499d82; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

taken by GT4: test_barrow_end, test_barrow_mouth, test_every_script_loads. Both runs of test_db_barrow_e2e: superseded by 1231_225052_dungeons-t42-p4 (GT3), not run here.

**test_barrow_end on 53499d82: 9 of 11; both reds (BE2, BE2b) are the stone's prompt, which is "" now.** Green on older shas. Read from the code, not tried: since 4c331cd75b ("the great stone waits with its words till the fight is over") `use_at` gives no "stone" while `boss_live()` is `engaged` and not `finished` (barrow_end.gd:120, `_in_a_fight`). The test walks its hero through the hall with the king alive, so he is engaged. If so the test wants the king settled, or not there, before BE2. One thing to look at in the game: a hero who has got away from him alive reads nothing either, as long as `engaged` stands.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_barrow_end | - | RED (exit 1) | 324 | 4.8 | 0 | - | 53499d82 |
| test_barrow_mouth | - | PASS | 385 | 4.8 | 0 | - | 53499d82 |
| test_every_script_loads | - | PASS | 197 | 3.3 | 0 | - | 53499d82 |

test_barrow_end, the failing lines:
```
  [FAIL] BE2b a metre behind the stone nothing to read, a metre before it the stone: ["", ""]
  [FAIL] BE2 chest, stone, between, way out, 34 m from it: ["[@interact] Open the chest", "", "", "[@interact] Climb back up", ""]
SUMMARY test_barrow_end: 9 passed, 2 failed
```
