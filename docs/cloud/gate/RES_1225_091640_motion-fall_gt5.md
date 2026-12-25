# Result 1225_091640_motion-fall_gt5 (final, 10:10 UTC, by GT5; 5 of 5)
- taken by GT5, 2026-12-25 09:18 UTC
- branch: claude/prod-motion-fall-save @ 5088f937; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 194 | 2.9 | 0 | 0 |
| test_defeat_frame | **red** (exit 1) | 486 | 4.4 | 0 | 2 |
| test_health_and_minute | **red** (exit 1) | 594 | 4.6 | 2 | 1 |
| test_health_and_minute_the_plant_on_53c19c05 | **red** (exit 1) | 489 | 4.6 | 3 | 1 |
| test_defeat_frame_alone | **red** (exit 1) | 184 | 4.4 | 828656 | 2 |



### test_defeat_frame: failing lines
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 136 ms, clock 295 ms, an hour's step 0.1 ms]
```

### test_health_and_minute: 6 lines
```
  PASS HM1 F9 gives back the health, the stamina and the minute of the save  [23.0, 40.0, 1121.0, 1121.0]
  PASS HM2 the Chronicle's next hour comes at 19:00  [1080, 1080, 1140, 1141.0]
  FAIL HM3 beaten before the load: the save's health; saved beaten: up as after a fall  [23.0, 25.0]
  PASS HM6 saved in the tick he falls: the fall is paid and in the save  [true, true, 1, 2, 50.0]
  PASS HM4 an old save wakes him whole, as before  [100.0, 0.0, 0]
  PASS HM5 Continue from the title gives the same  [true, 31.0, 7.0, 7.00333333333333]
```

### test_health_and_minute: failing lines
```
  FAIL HM3 beaten before the load: the save's health; saved beaten: up as after a fall  [23.0, 25.0]
SCRIPT ERROR: Invalid access to property or key 'design' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'landscape' on a base object of type 'previously freed'.
HEALTH AND MINUTE: FAIL (6 checks, 1 failed)
```

### test_health_and_minute_the_plant_on_53c19c05: 6 lines
```
  PASS HM1 F9 gives back the health, the stamina and the minute of the save  [23.0, 40.0, 1121.0, 1121.0]
  PASS HM2 the Chronicle's next hour comes at 19:00  [1080, 1080, 1140, 1141.0]
  FAIL HM3 beaten before the load: the save's health; saved beaten: up as after a fall  [23.0, 25.0]
  FAIL HM6 saved in the tick he falls: the fall is paid and in the save  [true, false, 1, 1, 40.0]
  PASS HM4 an old save wakes him whole, as before  [100.0, 1200.0, 1200]
  PASS HM5 Continue from the title gives the same  [true, 31.0, 1207.0, 1207.0066712]
```

### test_health_and_minute_the_plant_on_53c19c05: failing lines
```
  FAIL HM3 beaten before the load: the save's health; saved beaten: up as after a fall  [23.0, 25.0]
SCRIPT ERROR: Invalid access to property or key 'design' on a base object of type 'Nil'.
  FAIL HM6 saved in the tick he falls: the fall is paid and in the save  [true, false, 1, 1, 40.0]
SCRIPT ERROR: Invalid access to property or key 'design' on a base object of type 'previously freed'.
SCRIPT ERROR: Invalid access to property or key 'landscape' on a base object of type 'previously freed'.
HEALTH AND MINUTE: FAIL (6 checks, 2 failed)
```

### test_defeat_frame_alone: failing lines
```
SCRIPT ERROR: Assertion failed: region plan: config schema not found at /home/user/w/5088f937/data/config/schema.json
ERROR: Condition "len == 0" is true. Returning: FAILED
SCRIPT ERROR: Invalid access to property or key 'nodes' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'hamlets' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'basin' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid type in function 'new' in base 'GDScript'. Cannot convert argument 2 from Nil to Dictionary.
SCRIPT ERROR: Out of bounds get index '2805' (on base: 'PackedInt32Array')
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '17' (on base: 'PackedFloat64Array')
SCRIPT ERROR: Out of bounds get index '17' (on base: 'PackedFloat64Array')
SCRIPT ERROR: Out of bounds get index '2805' (on base: 'PackedInt32Array')
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '17' (on base: 'PackedFloat64Array')
SCRIPT ERROR: Out of bounds get index '17' (on base: 'PackedFloat64Array')
SCRIPT ERROR: Out of bounds get index '2805' (on base: 'PackedInt32Array')
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '17' (on base: 'PackedFloat64Array')
SCRIPT ERROR: Out of bounds get index '17' (on base: 'PackedFloat64Array')
SCRIPT ERROR: Out of bounds get index '2805' (on base: 'PackedInt32Array')
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '17' (on base: 'PackedFloat64Array')
SCRIPT ERROR: Out of bounds get index '17' (on base: 'PackedFloat64Array')
SCRIPT ERROR: Out of bounds get index '2805' (on base: 'PackedInt32Array')
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '17' (on base: 'PackedFloat64Array')
SCRIPT ERROR: Out of bounds get index '17' (on base: 'PackedFloat64Array')
SCRIPT ERROR: Out of bounds get index '2805' (on base: 'PackedInt32Array')
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '17' (on base: 'PackedFloat64Array')
SCRIPT ERROR: Out of bounds get index '17' (on base: 'PackedFloat64Array')
SCRIPT ERROR: Out of bounds get index '2805' (on base: 'PackedInt32Array')
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '0' (on base: 'PackedFloat32Array')
SCRIPT ERROR: Out of bounds get index '17' (on base: 'PackedFloat64Array')
```

## Notes
- test_health_and_minute on 5088f937: **HM6, the cure's own row, is green. HM3 is red: saved beaten and loaded, he is up with 25 health where the row wants 40** (the save's 23 is kept as it should be); the plant's run, under way, will say whether the cure brought that. The two SCRIPT ERRORs are the map's: chart_ground.gd:302 and 303, _draw_trees, reads the valley's landscape after a load has freed that valley. claude/prod-ui-country-map 0acb6255 ('a map sheet stops when its valley goes') was written against that. test_defeat_frame: DF3 is a time (cpu 136 ms, 100 allowed) with two games beside; once more alone.
- **The plant bites: on 53c19c05 HM6 is red as it must be (the fall is not paid, 40.0). HM3 is red there too with the same two numbers, 23 and 25, so it is not the cure's:** after a load of a save made beaten he is up with 25 on both, and the row asks for 40. The two commits differ in three lines of living_valley.gd.
