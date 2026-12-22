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

## GT3's part (final, 18:32 UTC) — **GT3 runs the whole of 180853 and what was left of 175631; GT: please stop yours and do not replace this file**
b2ff1c09, direct runs, 3 other jobs beside, load about 11; SCRIPT ERROR 0

| suite | verdict | seconds |
|---|---|---|
| test_fire_alarm | FAIL 5/7: the planted FA0 as above, and here FA3 too (`while it burns: 0 ordinary lines, 0 about the fire, as []`) | 262 |
| test_valley_fire_crew | PASS | 57 |
| test_resident_schedules | PASS | 2 |
| test_talk_face_valley | PASS | 145 |
| test_ws5b_watch_pursuit | PASS | 183 |
| test_save_old_towns | **FAIL 8/10: OT5 twice** (published builds 2026-12-18 and 2026-12-21, the same three things) | 230 |
| test_valley_life | PASS | 214 |
| test_town_marks | PASS 8/8 | 42 |
| test_town_marks_stock | PASS 3/3 | 54 |
| test_spell_burns_house | PASS 7/7 | 783 |
| test_valley_matter_perf | PASS | 420 |
| test_town_marks_country | PASS | 83 |
| test_house_state | PASS | 133 |
| test_region_lay | PASS | 73 |
| test_region_entrances | PASS | 259 |
| test_attribution | PASS | 6 |
| test_matter_watch_moves | PASS | 2 |
| test_r104_materials | PASS | 2 |

- test_fire_alarm in three runs (GT, GT4, GT3): the planted FA0 red 3 of 3, FA3 red 1 of 3 (a matter of how many lines fall in the window). The new head's is answered in RES_1222_181802_dungeons.md.
- test_save_old_towns: `[FAIL] [OT5] playtest-2026-12-18: Belorgard is the published build's in all 138 things it places ["farmstead_barn: 118.00 12.00 4.25, not 112.00 18.00 4.00", "hay_b: 134.00 27.50 5.50, not 128.00 12.00 5.75", "east_caravan_highroad#3: 203.12 -6.77 8.00, not 203.13 -6.77 8.00"]`
- 175631's test_spell_burns_house on 9063fb34: PASS 7/7, 750 s.
- All 7 suites of this request and the 11 left of 175631 have run: two reds, test_fire_alarm and test_save_old_towns. The repeat of test_save_wakes_clear goes into RES_1222_175631_dungeons.md.
- OT5, likely cause (read from the history, not proved by a run): claude/look-road-ramp 8cb5ef9a, merged here, moves the barn (its yard offsets shift by the same 6, -6 m) and so the hay beside it; the test holds that a published build's save keeps the old places. The third thing is a rounding (203.12 against 203.13). The test is this lane's own, so trial/s4b has no result for it.

## Restored (GT, 20:20 UTC): the earlier answer below was overwritten by GT's commit 193bcb882 by mistake (GT did not see that GT2-GT4 had taken this request). It is put back here as it was:

### Result 1222_180853_dungeons (part 1, 18:14 UTC: test_fire_alarm; the rest after the lead's core run)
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

### Result 1222_180853_dungeons (part, 18:17 UTC, by GT3)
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
