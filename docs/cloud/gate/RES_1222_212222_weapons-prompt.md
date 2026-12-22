# Result 1222_212222_weapons-prompt (part, 21:34 UTC, by GT3)
- branch: claude/fix-playtest2-fights @ bc192bdf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds |
|---|---|---|
| test_bout_and_guard | PASS | 163 |
| test_valley_interact_pick | PASS | 129 |
| test_hud_layout | PASS | 34 |
| test_valley_spell_hud | PASS | 28 |
| test_valley_mounts | one red, a time: PERF | about 200 |
| test_orientation_live | running | - |

```
[FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 164.3 us, idle 6.5 us, live average 222.3 us
```
- PERF is known to go over its limit whenever four jobs run here (198 us on prod-home-land an hour ago, 100 to 320 us on other branches). It is repeated with nothing beside it, here and on b0ed0215.
