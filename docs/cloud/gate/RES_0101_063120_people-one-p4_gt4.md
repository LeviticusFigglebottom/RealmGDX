# Result 0101_063120_people-one-p4_gt4 (FINAL)
- branch: claude/prod-people-p4-join; run on 9c5667d7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 0

**test_own_past on 9c5667d7 (1180 s, the one row below is its only red): your cure holds for all five pasts. "OP6 nobody else of the five claims a past with him" is green for the debt, and its plant catches it.** One red row, a plant: "P as it was, hearing her out cost him her regard -- [-150, -150]". The plant sets her regard back to what the book says, and here it stands at just that already (op -15, times 10), so nothing can be seen. Raise it first (say to 200 by `set_rel`), then `planted_reset` and `_met`, and the row can tell the two apart. The row before it, "putting it off costs nothing", is green. test_every_script_loads is green.

**test_fallen_ruler_told on 9c5667d7: 9 of 9, green,** FR04 in all its rows. test_talk_menu follows next.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 250 | 3.5 | 0 | - | 9c5667d7 |
| test_fallen_ruler_told | - | PASS | 292 | 5.0 | 0 | - | 9c5667d7 |
| test_own_past | - | RED (exit 1) | 1177 | 5.2 | 0 | - | 9c5667d7 |
| test_talk_menu | - | PASS | 691 | 6.1 | 0 | - | 9c5667d7 |

test_own_past, the failing lines:
```
  [FAIL] P as it was, hearing her out cost him her regard -- [-150, -150]
```
