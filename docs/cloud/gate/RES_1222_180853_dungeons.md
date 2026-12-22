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
