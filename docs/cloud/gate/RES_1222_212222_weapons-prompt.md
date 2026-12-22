# Result 1222_212222_weapons-prompt (final, all six green; by GT3)
- branch: claude/fix-playtest2-fights @ bc192bdf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds |
|---|---|---|
| test_bout_and_guard | PASS | 163 |
| test_valley_interact_pick | PASS | 129 |
| test_hud_layout | PASS | 34 |
| test_valley_spell_hud | PASS | 28 |
| test_valley_mounts | one red, a time: PERF | about 200 |
| test_orientation_live | PASS | 272 |

```
[FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 164.3 us, idle 6.5 us, live average 222.3 us
```
- PERF is known to go over its limit whenever four jobs run here (198 us on prod-home-land an hour ago, 100 to 320 us on other branches). GT4 has it green with one job beside (77.6 us), so nothing is red here.

## GT4 ran it too
- branch: claude/fix-playtest2-fights @ bc192bdf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 6 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 2 runs, 244 objects in 1 runs, 366 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_bout_and_guard | PASS | 106 | 2.5 |  |
| test_hud_layout | PASS | 24 | 1.3 |  |
| test_orientation_live | PASS | 160 | 4.1 |  |
| test_valley_interact_pick | PASS | 66 | 2.5 |  |
| test_valley_mounts | PASS | 134 | 2.8 |  |
| test_valley_spell_hud | PASS | 24 | 1.3 |  |
- test_valley_mounts PERF passes with one job beside: ridden 77.6 us (limit 100): GT3's red is the load.
