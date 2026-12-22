# Result 1222_180853_dungeons (part 1, 18:14 UTC: test_fire_alarm; the rest after the lead's core run)
- branch: claude/prod-burnt @ b2ff1c09; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, 3 other jobs beside
- test_fire_alarm: **FAIL** (exit 1, 194 s, 2.5 GB); SCRIPT ERROR 0, engine ERROR 0. Its whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] [FA0] planted: before the fire 1 ordinary lines, 0 about fire
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.574894, 11.4922)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576888, 11.49999)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
  [PASS] [FA1] the fire at cottage_nw calls 17 of 19: 5 of the household, 4 of the watch
  [PASS] [FA2] 17 stand and watch, each in their place []
  [PASS] [FA3] while it burns: 0 ordinary lines, 1 about the fire, as ["Mind your backs!"]
  [FAIL] [FA0] planted: with the alarm unhooked they say 0 ordinary lines before a burning house
  [PASS] [FA4] 9 of those called carry water
  [PASS] [FA5] over: they say ["Those poor people.", "I can still smell it.", "It\'s out. It\'s out."]; then 0 are still at it
SUMMARY: 6/7 PASS, 1 FAIL
```

# Result 1222_180853_dungeons (part, 18:17 UTC, by GT3)
- branch: claude/prod-burnt @ b2ff1c09; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside, load about 11

| suite | verdict | seconds |
|---|---|---|
| test_fire_alarm | **FAIL 5/7: FA3 and the planted FA0**; repeat follows | 262 |
| test_valley_fire_crew | PASS | 57 |
| test_resident_schedules | PASS | 2 |

test_fire_alarm, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] [FA0] planted: before the fire 1 ordinary lines, 0 about fire
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.574894, 11.4922)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576888, 11.49999)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
  [PASS] [FA1] the fire at cottage_nw calls 16 of 19: 5 of the household, 4 of the watch
  [PASS] [FA2] 16 stand and watch, each in their place []
  [FAIL] [FA3] while it burns: 0 ordinary lines, 0 about the fire, as []
  [FAIL] [FA0] planted: with the alarm unhooked they say 0 ordinary lines before a burning house
  [PASS] [FA4] 6 of those called carry water
  [PASS] [FA5] over: they say ["It\'s out. It\'s out.", "Those poor people.", "Look what\'s left."]; then 0 are still at it
SUMMARY: 5/7 PASS, 2 FAIL
```
- Both reds are silence: no line at all was said while the house burned, with the alarm hooked (FA3) and with it unhooked (the planted FA0). SCRIPT ERROR 0.
- running: test_spell_burns_house, test_ws5b_watch_pursuit, test_talk_face_valley; then test_valley_life and the 11 suites left of 175631.
