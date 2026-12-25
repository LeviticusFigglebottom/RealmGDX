# Result 1225_101523_motion-cost4_gt4 (final)
- branch: claude/prod-motion-ride; run on 43c53166, e6a20152; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 12 pass, 0 not green; SCRIPT ERROR 0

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
