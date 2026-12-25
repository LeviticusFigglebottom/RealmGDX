# Result 1225_122508_perf-hbench_gt5 (final, 15:23 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-25 13:53 UTC, whole; it runs with nothing beside it, after GT5's batch 9 rows
- branch: claude/prod-perf-horse-bench @ 9bcf9212; Godot 4.8-beta5 Linux headless (no GPU)

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| horse_bench_new_old_new | exit 0 | 387 | 0.0 | 0 | 0 |

### horse_bench_new_old_new: 73 lines
```
RUN new1 exit 0
PART    0.06 us  (an empty call)
PART    4.92 us  ground_y
PART    2.71 us  water_y
PART    1.71 us  on_road
PART    0.42 us  inside
PART    0.39 us  rf
PART    1.05 us  turn_rate_at
PART    0.93 us  band_of
PART   39.86 us  _blocked_along
PART   13.11 us  _wall_at 4 m
PART   13.87 us  _past
PART   13.66 us  _clear_ahead
PART    0.33 us  _carried
PART    8.64 us  foot_y
PART    1.43 us  _stamina
PART   23.40 us  _apply_visual
PART    2.80 us  _apply_frame
TICK ridden 177.1 us, idle 7.8 us
TICK ridden 189.4 us, idle 8.0 us
TICK ridden 189.8 us, idle 7.9 us
TICK ridden 193.7 us, idle 8.0 us
TICK ridden 192.8 us, idle 7.9 us
TRACK 4608 rows, 4565 turned away, sum 69086f368f0323cfa13f0ef87c7852b2
RUN old1 exit 0
PART    0.06 us  (an empty call)
PART    4.96 us  ground_y
PART    2.65 us  water_y
PART    1.79 us  on_road
PART    0.49 us  inside
PART    0.37 us  rf
PART    1.04 us  turn_rate_at
PART    0.94 us  band_of
PART   43.15 us  _blocked_along
PART   13.50 us  _wall_at 4 m
PART   14.12 us  _past
PART   14.08 us  _clear_ahead
PART    0.59 us  _carried
PART    8.64 us  foot_y
PART    2.36 us  _stamina
PART   23.76 us  _apply_visual
PART    2.77 us  _apply_frame
TICK ridden 205.0 us, idle 8.9 us
TICK ridden 213.2 us, idle 11.0 us
TICK ridden 211.5 us, idle 9.2 us
TICK ridden 211.8 us, idle 8.7 us
TICK ridden 212.4 us, idle 9.3 us
TRACK 4608 rows, 4565 turned away, sum 69086f368f0323cfa13f0ef87c7852b2
RUN new2 exit 0
PART    0.07 us  (an empty call)
PART    4.93 us  ground_y
PART    2.79 us  water_y
PART    1.77 us  on_road
PART    0.46 us  inside
PART    0.37 us  rf
PART    1.03 us  turn_rate_at
PART    0.95 us  band_of
PART   40.74 us  _blocked_along
PART   13.21 us  _wall_at 4 m
PART   13.92 us  _past
PART   13.95 us  _clear_ahead
PART    0.33 us  _carried
PART    8.78 us  foot_y
PART    1.39 us  _stamina
PART   23.56 us  _apply_visual
PART    2.80 us  _apply_frame
TICK ridden 173.4 us, idle 7.2 us
TICK ridden 186.0 us, idle 8.0 us
TICK ridden 192.4 us, idle 7.9 us
TICK ridden 194.0 us, idle 8.0 us
TICK ridden 192.1 us, idle 8.1 us
TRACK 4608 rows, 4565 turned away, sum 69086f368f0323cfa13f0ef87c7852b2
CMP track_old1 and track_new1 are the same
```

## Notes
- **New against old, one after the other with nothing beside: the ridden tick is 177 to 194 us new, 205 to 213 old, and the second new run stands above; about a tenth less. The tracks are the same (cmp, and the sums 69086f36...).** The parts that moved: _stamina 1.4 for 2.4 us, _blocked_along 40 for 43.
