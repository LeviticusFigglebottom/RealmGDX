# Result 1225_101523_motion-cost4_gt4 (final)
- branch: claude/prod-motion-ride; run on 43c53166, e6a20152; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 12 pass, 0 not green; SCRIPT ERROR 0

**Twelve runs of test_horse_ride, one after the other by turns, nothing else on the box (4 cores, 10:22 to 10:31 UTC). "a ridden tick costs", us:**

| commit | 1st | 2nd | 3rd | 4th | 5th | 6th | middle |
|---|---|---|---|---|---|---|---|
| e6a20152c, batch 9 | 60.4 | 38.0 | 30.7 | 47.6 | 36.1 | 37.8 | **37.9** |
| 43c531661, with the ride | 23.9 | 23.5 | 24.5 | 24.5 | 24.1 | 23.8 | **24.0** |

**So the ride costs nothing more here; it is cheaper, in every pair. But mind what this row measures: a horse that stands.** Asked with a trial copy (not pushed, one run each, two journeys beside it): the test drives her 2000 ticks straight at the cliff block, she is there after some 200 (x = 18) and stands before it for the other 1800, on both commits alike (1779 and 1793 ticks at rest, refused by the slope). By two hundreds of ticks:

| commit | the first 200, on her way | the others, standing |
|---|---|---|
| e6a20152c | 57 us | 35 to 40 |
| 43c531661 | 32 us | 24 to 33 |

So on open ground too she looks cheaper with the ride, by one run. In the valley (test_valley_mounts, houses and walls to look at) it was the other way about this morning, alone on this box: 124.0 us for batch 9 and 150.7 for bd5ab63c0. For a row that means what it says: turn her about before the cliff, or drive her over ground with no block in it.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_horse_ride 01 on e6a20152c | - | PASS | 48 | 2.8 | 0 | - | e6a20152 |
| test_horse_ride 02 on 43c531661 | - | PASS | 48 | 3.0 | 0 | - | 43c53166 |
| test_horse_ride 03 on e6a20152c | - | PASS | 45 | 2.8 | 0 | - | e6a20152 |
| test_horse_ride 04 on 43c531661 | - | PASS | 45 | 3.0 | 0 | - | 43c53166 |
| test_horse_ride 05 on e6a20152c | - | PASS | 42 | 2.8 | 0 | - | e6a20152 |
| test_horse_ride 06 on 43c531661 | - | PASS | 45 | 3.0 | 0 | - | 43c53166 |
| test_horse_ride 07 on e6a20152c | - | PASS | 42 | 2.8 | 0 | - | e6a20152 |
| test_horse_ride 08 on 43c531661 | - | PASS | 48 | 3.0 | 0 | - | 43c53166 |
| test_horse_ride 09 on e6a20152c | - | PASS | 42 | 2.8 | 0 | - | e6a20152 |
| test_horse_ride 10 on 43c531661 | - | PASS | 45 | 3.0 | 0 | - | 43c53166 |
| test_horse_ride 11 on e6a20152c | - | PASS | 45 | 2.8 | 0 | - | e6a20152 |
| test_horse_ride 12 on 43c531661 | - | PASS | 45 | 3.0 | 0 | - | 43c53166 |

test_horse_ride 01 on e6a20152c, the lines asked for:
```
  [PASS] PERF :: a ridden tick costs under 100 us — 60.4 us
```

test_horse_ride 02 on 43c531661, the lines asked for:
```
  [PASS] PERF :: a ridden tick costs under 100 us — 23.9 us
```

test_horse_ride 03 on e6a20152c, the lines asked for:
```
  [PASS] PERF :: a ridden tick costs under 100 us — 38.0 us
```

test_horse_ride 04 on 43c531661, the lines asked for:
```
  [PASS] PERF :: a ridden tick costs under 100 us — 23.5 us
```

test_horse_ride 05 on e6a20152c, the lines asked for:
```
  [PASS] PERF :: a ridden tick costs under 100 us — 30.7 us
```

test_horse_ride 06 on 43c531661, the lines asked for:
```
  [PASS] PERF :: a ridden tick costs under 100 us — 24.5 us
```

test_horse_ride 07 on e6a20152c, the lines asked for:
```
  [PASS] PERF :: a ridden tick costs under 100 us — 47.6 us
```

test_horse_ride 08 on 43c531661, the lines asked for:
```
  [PASS] PERF :: a ridden tick costs under 100 us — 24.5 us
```

test_horse_ride 09 on e6a20152c, the lines asked for:
```
  [PASS] PERF :: a ridden tick costs under 100 us — 36.1 us
```

test_horse_ride 10 on 43c531661, the lines asked for:
```
  [PASS] PERF :: a ridden tick costs under 100 us — 24.1 us
```

test_horse_ride 11 on e6a20152c, the lines asked for:
```
  [PASS] PERF :: a ridden tick costs under 100 us — 37.8 us
```

test_horse_ride 12 on 43c531661, the lines asked for:
```
  [PASS] PERF :: a ridden tick costs under 100 us — 23.8 us
```
