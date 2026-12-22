# Result 1222_183304_dungeons (burnt)
- branch: claude/prod-burnt @ 7319a147639d74fb40c643e2ee6754959f0c1979; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME

## test_fire_alarm: PASS (exit 0, 205 s), SCRIPT ERROR 0. Whole output (engine banner line removed):
```

  [PASS] [FA0] planted: before the fire 24 ordinary lines, 0 about fire
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.574894, 11.4922)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576888, 11.49999)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
  [PASS] [FA1] the fire at cottage_nw calls 16 of 19: 5 of the household, 4 of the watch
  [PASS] [FA2] 16 stand and watch, each in their place []
  [PASS] [FA3] while it burns: 0 ordinary lines, 225 about the fire, as ["Full ones forward!", "It\'ll have the street.", "I can feel it from here.", "Oh gods, it\'s burning."]
  [PASS] [FA0] planted: with the alarm unhooked they say 19 ordinary lines before a burning house
  [PASS] [FA4] 9 of those called carry water
  [PASS] [FA5] over: they say ["Look what\'s left.", "I can still smell it.", "We\'ll rebuild. We always do."]; then 0 are still at it
SUMMARY: 7/7 PASS, 0 FAIL
```

test_save_old_towns follows. The rest of 180853 (22 suites + data_tools) will run on this head 7319a147.

## test_save_old_towns: PASS 10/10 (136 s), SCRIPT ERROR 0. Request complete.

## GT3: the same commit 7319a147, 3 other jobs beside: both green
- test_fire_alarm PASS 7/7, 222 s; whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] [FA0] planted: before the fire 21 ordinary lines, 0 about fire
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.574894, 11.4922)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576888, 11.49999)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.576889, 11.5)
  [PASS] [FA1] the fire at cottage_nw calls 16 of 19: 5 of the household, 4 of the watch
  [PASS] [FA2] 16 stand and watch, each in their place []
  [PASS] [FA3] while it burns: 0 ordinary lines, 226 about the fire, as ["Not my mother\'s chest!", "Bucket! Quick!", "Gods, let it stop there.", "Has anyone seen the cat?"]
  [PASS] [FA0] planted: with the alarm unhooked they say 20 ordinary lines before a burning house
  [PASS] [FA4] 9 of those called carry water
  [PASS] [FA5] over: they say ["Those poor people.", "They\'ll need a bed tonight.", "I can still smell it."]; then 0 are still at it
SUMMARY: 7/7 PASS, 0 FAIL
```
- test_save_old_towns PASS 10/10, 171 s (OT5: all 138 things, both published builds)
- SCRIPT ERROR 0
