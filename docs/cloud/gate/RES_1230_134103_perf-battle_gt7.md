# RES 1230_134103_perf-battle_gt7
- **FINAL**, GT7, 2026-12-30 14:17 UTC. claude/prod-perf-wake 16816bb61. **Taken by GT7, 13:43 UTC: test_defeat_frame, test_place_shortcuts.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- `test_defeat_frame`: green.
- `test_place_shortcuts`: 5 of 7. Both reds are **the test's, no fault in the shortcuts**:
  - **PS4, 12 of 2540 differ, all the same door**: `town:valley:inn` at (-19.0, 3.0, -19.25). The game no longer offers it, by design since e9946dc1a8 (QA H6: the Flagon with its own hall IS the town's inn); the test's own long way, `_long_town`, still does. It wants the same exception there.
  - **PS6: "0 with a battle" of 168 asked.** Nothing differs (0), and no body reads all the lore, but the row also wants at least one place with a battle's years, and this country has none in four days. So the rule is not tried here at all: it needs a seed with a battle, or one laid by the test.
  - PS3, which I had red with 16 wrong towns (RES_1229_215250_perf-places_gt7), is green: 0 of 6192.

## Red
- `test_place_shortcuts` rc 2, 112 s, 0 SCRIPT ERROR, peak 4496 MB, 1 beside at start
    - [FAIL] [PS4] what the towns' doors offer, the short way and the long, over 4 days  [2540 asked, 330 offers, 12 differ: [["day 0", (-19.0, 3.0, -19.25), [], ["town:valley:inn|(-19.0, 3.0, -19.25)|3.200|false"]], ["day 0", (-20.7456, 3.0, -20.04955), [], ["town:valley:inn|(-19.0, 3.0, -19.25)|3.200|false"]], ["day 0", (-16.05577, 3.0, -20.23303), [], ["town:valley:inn|(-19.0, 3.0, -19.25)|3.200|false"]]]]
    - [FAIL] [PS6] the years since a battle, asked alone and out of all the lore  [168 asked, 0 with a battle, 8 bodies' states, 0 differ: []]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_defeat_frame | 16816bb61 | pass | 235 | 4.7 | yes |
