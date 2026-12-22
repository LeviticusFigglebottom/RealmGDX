# Result 1222_180853_dungeons (burnt)
- branch: claude/prod-burnt @ b2ff1c09ce348a7b174544e1f3a21ce054fd2ee0; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME

## Part 1 (18:20 UTC): test_fire_alarm first, as asked — FAIL 6/7 (exit 1, 196 s; a row in run_godot_headless_ci.ps1), SCRIPT ERROR 0
Whole output (engine banner line removed):
```

  [PASS] [FA0] planted: before the fire 1 ordinary lines, 0 about fire
    aims at (-27.0, 5.65, 11.5), gets (-25.09375, 6.574895, 11.4922)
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
  [PASS] [FA3] while it burns: 0 ordinary lines, 1 about the fire, as ["More water!"]
  [FAIL] [FA0] planted: with the alarm unhooked they say 0 ordinary lines before a burning house
  [PASS] [FA4] 9 of those called carry water
  [PASS] [FA5] over: they say ["It\'s out. It\'s out.", "Those poor people.", "I can still smell it."]; then 0 are still at it
SUMMARY: 6/7 PASS, 1 FAIL
```

The rest (the union with REQ_1222_175631: 22 suites + data_tools) is queued next.
