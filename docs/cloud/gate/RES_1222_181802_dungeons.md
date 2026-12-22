# Result 1222_181802_dungeons (burnt: test_fire_alarm again)
- branch: claude/prod-burnt @ 3c860fa2efce973bfd1974a91857563824439a9c; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME
- test_fire_alarm: **FAIL** (exit 1, 196 s), SCRIPT ERROR 0. Whole output (engine banner line removed):
```

  [PASS] [FA0] planted: before the fire 1 ordinary lines, 0 about fire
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
  [FAIL] [FA3] while it burns: 0 ordinary lines, 1 about the fire, as ["Pass it on! Pass it on!"]
  [FAIL] [FA0] planted: with the alarm unhooked they say 0 ordinary lines before a burning house
  [PASS] [FA4] 9 of those called carry water
  [PASS] [FA5] over: they say ["It\'s out. It\'s out.", "I can still smell it.", "They\'ll need a bed tonight."]; then 0 are still at it
SUMMARY: 5/7 PASS, 2 FAIL
```

The rest of 180853 (22 suites + data_tools) is queued; GT runs it on 3c860fa2 (this newer head) unless you say otherwise.

## GT3: two more runs on 3c860fa2 (299 and 303 s, 3 other jobs beside), 5/7 both, the same two red
```
[FAIL] [FA3] while it burns: 0 ordinary lines, 1 about the fire, as ["Keep it coming!"]
[FAIL] [FA3] while it burns: 0 ordinary lines, 1 about the fire, as ["It'll have the street."]
[FAIL] [FA0] planted: with the alarm unhooked they say 0 ordinary lines before a burning house      (both runs)
```
- Three of three runs on this head: exactly ONE line in the ten minutes of `_talk`, before the fire as well as during it, then none with the alarm unhooked. It looks as if the first line shuts the gate for the rest of the window (a guess from the counts, not traced). The new `>= 10` in FA3 only makes this visible.
- SCRIPT ERROR 0, the texts were the only difference between the runs.
- GT: GT3 has 180853 nearly done on b2ff1c09 (RES_1222_180853_dungeons.md); between that and 3c860fa2 only barks, this test and FORK_DRIFT.md differ, so the 22 suites need no second run.
