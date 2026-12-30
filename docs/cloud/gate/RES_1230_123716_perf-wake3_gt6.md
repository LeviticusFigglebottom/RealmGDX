# Result 1230_123716_perf-wake3_gt6 (complete, by GT6)
- branch: claude/prod-perf-wakediag-3 @ 7d025378; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 4; leak or orphan lines: 0

taken by GT6: suites test_wake_probe, 12:37 UTC. **What is not named here is free.**

A diagnosis, no verdict: run twice, one after the other, no other suite beside it. All WAKEPART lines are quoted whole.

**As committed the probe does not compile** (7d025378, test_wake_probe.gd:15 and 17): the inner class `Mark` calls `mark()`, a function of the script round it, which an inner class cannot see. The two REPAIRED_COPY runs hand it over as a Callable (`Mark.new("first", -1000000, mark)`, and `to.call("pr." + tag)` in the class); nothing else is changed.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wake_probe | 7d025378 | **FAIL** rc=1 | 2 | 0.0 | 2 |
| test_wake_probe (second_run) | 7d025378 | **FAIL** rc=1 | 2 | 0.0 | 2 |
| test_wake_probe (REPAIRED_COPY_run_1) | 7d025378 | pass | 110 | 4.7 | 0 |
| test_wake_probe (REPAIRED_COPY_run_2) | 7d025378 | pass | 106 | 4.6 | 0 |

**test_wake_probe** @ 7d025378 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Function "mark()" not found in base self.
SCRIPT ERROR: Parse Error: Function "mark()" not found in base self.
```

test_wake_probe @ 7d025378, lines asked for:
```
(none printed)
```

**test_wake_probe (second_run)** @ 7d025378 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Function "mark()" not found in base self.
SCRIPT ERROR: Parse Error: Function "mark()" not found in base self.
```

test_wake_probe (second_run) @ 7d025378, lines asked for:
```
(none printed)
```

test_wake_probe (REPAIRED_COPY_run_1) @ 7d025378, lines asked for:
```
WAKEPART --- barrow
WAKEPART f16 50 ms  card true laid true jump true  { "pr.first": 0.0, "pr.last": 49.6, "before_physics": 0.1, "ph.first": 0.0, "ph.last": 0.0, "end": 0.3 }  {  }
WAKEPART f23 75 ms  card false laid true jump false  { "pr.first": 0.3, "pr.last": 59.8, "before_physics": 9.3, "ph.first": 0.0, "ph.last": 5.3, "end": 0.2 }  {  }
WAKEPART f24 38 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 26.0, "before_physics": 6.6, "ph.first": 0.0, "ph.last": 4.7, "end": 0.2 }  {  }
WAKEPART f25 31 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 22.3, "before_physics": 4.4, "ph.first": 0.0, "ph.last": 3.8, "end": 0.2 }  {  }
WAKEPART f26 81 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 71.7, "before_physics": 2.2, "ph.first": 0.0, "ph.last": 7.2, "end": 0.2 }  { "O.184": 18.2, "L.valley_onward.gd": 19.7, "B.309": 16.2, "VB.841": 16.9, "V.1241": 17.0, "L.valley_places.gd": 19.8 }
WAKEPART f27 31 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 25.6, "before_physics": 0.5, "ph.first": 0.0, "ph.last": 4.6, "end": 0.2 }  {  }
WAKEPART f28 53 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 45.3, "before_physics": 3.2, "ph.first": 0.0, "ph.last": 4.6, "end": 0.2 }  { "S.154": 15.5, "L.valley_open_sky.gd": 15.6, "W.178": 10.4, "L.road_life.gd": 10.6 }
WAKEPART f42 28 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 26.4, "before_physics": 0.1, "ph.first": 0.0, "ph.last": 1.5, "end": 0.2 }  { "V.1229": 4.3, "L.valley_places.gd": 4.3 }
WAKEPART f51 26 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 24.3, "before_physics": 0.2, "ph.first": 0.0, "ph.last": 1.5, "end": 0.2 }  { "L.valley_stories.gd": 5.6 }
WAKEPART f52 26 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 23.0, "before_physics": 0.3, "ph.first": 0.0, "ph.last": 2.8, "end": 0.2 }  {  }
WAKEPART longest 81 at frame 26 of 76
WAKEPART --- barrow
WAKEPART f16 42 ms  card true laid true jump true  { "pr.first": 0.0, "pr.last": 38.8, "before_physics": 0.0, "ph.first": 0.0, "ph.last": 0.0, "end": 3.0 }  {  }
WAKEPART f23 65 ms  card false laid true jump false  { "pr.first": 0.3, "pr.last": 60.1, "before_physics": 1.4, "ph.first": 0.0, "ph.last": 3.2, "end": 0.2 }  {  }
WAKEPART f24 60 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 53.6, "before_physics": 0.6, "ph.first": 0.0, "ph.last": 5.7, "end": 0.2 }  { "S.154": 16.4, "L.valley_open_sky.gd": 16.5, "W.178": 20.3, "L.road_life.gd": 20.4 }
WAKEPART f26 49 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 43.2, "before_physics": 1.3, "ph.first": 0.0, "ph.last": 4.1, "end": 0.2 }  { "O.184": 4.1, "L.valley_onward.gd": 4.2, "L.valley_places.gd": 4.5, "L.town_life.gd": 12.4 }
WAKEPART f64 36 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 32.7, "before_physics": 0.2, "ph.first": 0.0, "ph.last": 2.8, "end": 0.2 }  { "L.town_life.gd": 11.3 }
WAKEPART longest 65 at frame 23 of 76
WAKEPART --- barrow
WAKEPART f15 43 ms  card true laid true jump true  { "pr.first": 0.0, "pr.last": 40.9, "before_physics": 0.1, "ph.first": 0.0, "ph.last": 0.0, "end": 2.4 }  {  }
WAKEPART f22 63 ms  card false laid true jump false  { "pr.first": 0.2, "pr.last": 54.9, "before_physics": 2.4, "ph.first": 0.0, "ph.last": 4.9, "end": 0.1 }  {  }
WAKEPART f34 54 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 49.3, "before_physics": 1.4, "ph.first": 0.0, "ph.last": 3.0, "end": 0.2 }  { "S.154": 15.1, "L.valley_open_sky.gd": 15.2, "W.178": 18.6, "L.road_life.gd": 18.6 }
WAKEPART f37 39 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 34.8, "before_physics": 0.4, "ph.first": 0.0, "ph.last": 3.4, "end": 0.2 }  { "L.town_life.gd": 8.9 }
WAKEPART longest 63 at frame 22 of 75
WAKEPART --- open
WAKEPART f15 55 ms  card true laid true jump false  { "pr.first": 0.0, "pr.last": 39.3, "before_physics": 13.8, "ph.first": 0.0, "ph.last": 0.0, "end": 2.0 }  {  }
WAKEPART f19 143 ms  card false laid true jump false  { "pr.first": 0.3, "pr.last": 134.7, "before_physics": 1.9, "ph.first": 0.0, "ph.last": 6.4, "end": 0.2 }  {  }
WAKEPART f20 50 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 43.0, "before_physics": 0.6, "ph.first": 0.0, "ph.last": 5.9, "end": 0.2 }  { "S.154": 17.5, "L.valley_open_sky.gd": 17.6, "W.178": 6.0, "L.road_life.gd": 6.1 }
WAKEPART f33 35 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 25.8, "before_physics": 0.1, "ph.first": 0.0, "ph.last": 5.5, "end": 3.2 }  { "V.1229": 5.7, "L.valley_places.gd": 5.7 }
WAKEPART f34 29 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 26.8, "before_physics": 0.1, "ph.first": 0.0, "ph.last": 1.7, "end": 0.2 }  { "L.valley_stories.gd": 5.5 }
WAKEPART f38 78 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 61.3, "before_physics": 3.8, "ph.first": 0.0, "ph.last": 12.4, "end": 0.2 }  { "O.184": 6.5, "L.valley_onward.gd": 6.6, "BD.382": 15.8, "VB.841": 17.1, "V.1241": 17.3, "L.valley_places.gd": 19.9, "L.town_life.gd": 12.2 }
WAKEPART f53 26 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 7.9, "before_physics": 16.5, "ph.first": 0.0, "ph.last": 1.7, "end": 0.2 }  {  }
WAKEPART longest 143 at frame 19 of 75
WAKEPART --- open
WAKEPART f15 47 ms  card true laid true jump false  { "pr.first": 0.1, "pr.last": 44.3, "before_physics": 0.1, "ph.first": 0.0, "ph.last": 0.0, "end": 2.7 }  {  }
WAKEPART f19 70 ms  card false laid true jump false  { "pr.first": 0.3, "pr.last": 62.9, "before_physics": 1.4, "ph.first": 0.0, "ph.last": 5.5, "end": 0.2 }  {  }
WAKEPART f20 43 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 38.0, "before_physics": 0.3, "ph.first": 0.0, "ph.last": 4.4, "end": 0.2 }  { "S.154": 14.4, "L.valley_open_sky.gd": 14.8, "W.178": 5.7, "L.road_life.gd": 5.8 }
WAKEPART f39 25 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 22.0, "before_physics": 0.2, "ph.first": 0.0, "ph.last": 2.7, "end": 0.2 }  { "V.1229": 5.6, "L.valley_places.gd": 5.6 }
WAKEPART f43 108 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 101.4, "before_physics": 0.5, "ph.first": 0.0, "ph.last": 6.0, "end": 0.3 }  { "BD.382": 12.3, "VB.841": 61.2, "V.1241": 61.4, "L.valley_places.gd": 63.2, "L.town_life.gd": 10.4 }
WAKEPART f72 43 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 38.6, "before_physics": 0.4, "ph.first": 0.0, "ph.last": 3.1, "end": 0.4 }  { "BD.382": 14.9, "VB.841": 15.7, "V.1241": 15.8, "L.valley_places.gd": 16.6 }
WAKEPART longest 108 at frame 43 of 75
```

test_wake_probe (REPAIRED_COPY_run_2) @ 7d025378, lines asked for:
```
WAKEPART --- barrow
WAKEPART f17 43 ms  card true laid true jump true  { "pr.first": 0.0, "pr.last": 43.1, "before_physics": 0.1, "ph.first": 0.0, "ph.last": 0.0, "end": 0.3 }  {  }
WAKEPART f24 73 ms  card false laid true jump false  { "pr.first": 0.2, "pr.last": 58.9, "before_physics": 8.7, "ph.first": 0.0, "ph.last": 5.0, "end": 0.2 }  {  }
WAKEPART f25 56 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 47.9, "before_physics": 3.1, "ph.first": 0.0, "ph.last": 4.4, "end": 0.2 }  { "S.154": 15.6, "L.valley_open_sky.gd": 15.7, "W.178": 10.2, "L.road_life.gd": 10.4 }
WAKEPART f30 25 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 22.1, "before_physics": 0.2, "ph.first": 0.0, "ph.last": 2.8, "end": 0.2 }  {  }
WAKEPART f31 58 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 52.7, "before_physics": 1.3, "ph.first": 0.0, "ph.last": 3.4, "end": 0.2 }  { "O.184": 15.1, "L.valley_onward.gd": 16.2, "B.309": 12.1, "VB.841": 12.6, "V.1241": 12.7, "L.valley_places.gd": 15.1 }
WAKEPART f66 30 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 26.8, "before_physics": 0.3, "ph.first": 0.0, "ph.last": 2.9, "end": 0.2 }  { "L.valley_stories.gd": 8.1, "L.valley_villains.gd": 4.8 }
WAKEPART f67 29 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 26.2, "before_physics": 0.4, "ph.first": 0.0, "ph.last": 2.7, "end": 0.1 }  {  }
WAKEPART longest 73 at frame 24 of 77
WAKEPART --- barrow
WAKEPART f15 44 ms  card true laid true jump true  { "pr.first": 0.0, "pr.last": 41.6, "before_physics": 0.1, "ph.first": 0.0, "ph.last": 0.0, "end": 2.6 }  {  }
WAKEPART f22 64 ms  card false laid true jump false  { "pr.first": 0.3, "pr.last": 57.1, "before_physics": 1.4, "ph.first": 0.0, "ph.last": 4.8, "end": 0.2 }  {  }
WAKEPART f30 58 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 51.4, "before_physics": 3.2, "ph.first": 0.0, "ph.last": 3.4, "end": 0.3 }  { "S.154": 14.2, "L.valley_open_sky.gd": 14.3, "W.178": 16.3, "L.road_life.gd": 16.4 }
WAKEPART f38 30 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 25.8, "before_physics": 1.1, "ph.first": 0.0, "ph.last": 2.6, "end": 0.1 }  { "L.valley_places.gd": 4.3 }
WAKEPART f42 30 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 28.2, "before_physics": 0.2, "ph.first": 0.0, "ph.last": 1.6, "end": 0.3 }  { "L.town_life.gd": 10.5 }
WAKEPART longest 64 at frame 22 of 75
WAKEPART --- barrow
WAKEPART f16 50 ms  card true laid true jump true  { "pr.first": 0.0, "pr.last": 48.3, "before_physics": 0.1, "ph.first": 0.0, "ph.last": 0.0, "end": 1.2 }  {  }
WAKEPART f23 86 ms  card false laid true jump false  { "pr.first": 0.3, "pr.last": 78.3, "before_physics": 1.3, "ph.first": 0.0, "ph.last": 6.2, "end": 0.2 }  {  }
WAKEPART f24 66 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 54.6, "before_physics": 4.8, "ph.first": 0.0, "ph.last": 6.0, "end": 0.3 }  { "L.valley_stories.gd": 7.7 }
WAKEPART f25 43 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 33.2, "before_physics": 4.0, "ph.first": 0.0, "ph.last": 5.3, "end": 0.2 }  { "L.town_life.gd": 13.2 }
WAKEPART f26 60 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 53.0, "before_physics": 1.4, "ph.first": 0.0, "ph.last": 5.4, "end": 0.2 }  { "S.154": 14.3, "L.valley_open_sky.gd": 14.7, "W.178": 16.8, "L.road_life.gd": 16.9 }
WAKEPART f55 25 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 23.1, "before_physics": 0.2, "ph.first": 0.0, "ph.last": 1.7, "end": 0.2 }  { "L.town_life.gd": 11.7 }
WAKEPART longest 86 at frame 23 of 76
WAKEPART --- open
WAKEPART f15 38 ms  card true laid true jump false  { "pr.first": 0.1, "pr.last": 37.0, "before_physics": 0.1, "ph.first": 0.0, "ph.last": 0.0, "end": 1.3 }  {  }
WAKEPART f19 136 ms  card false laid true jump false  { "pr.first": 0.3, "pr.last": 128.5, "before_physics": 1.3, "ph.first": 0.0, "ph.last": 5.3, "end": 0.2 }  {  }
WAKEPART f20 55 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 38.7, "before_physics": 4.4, "ph.first": 0.0, "ph.last": 12.0, "end": 0.2 }  { "L.town_life.gd": 10.2 }
WAKEPART f22 40 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 34.1, "before_physics": 3.0, "ph.first": 0.0, "ph.last": 3.0, "end": 0.2 }  { "S.154": 15.0, "L.valley_open_sky.gd": 15.1, "W.178": 5.0, "L.road_life.gd": 5.0 }
WAKEPART f31 27 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 16.1, "before_physics": 0.1, "ph.first": 0.0, "ph.last": 10.4, "end": 0.2 }  {  }
WAKEPART f34 37 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 14.3, "before_physics": 18.9, "ph.first": 0.0, "ph.last": 3.3, "end": 0.2 }  {  }
WAKEPART f38 28 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 24.3, "before_physics": 0.2, "ph.first": 0.0, "ph.last": 3.0, "end": 0.3 }  { "L.valley_stories.gd": 6.4 }
WAKEPART f39 50 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 46.2, "before_physics": 0.4, "ph.first": 0.0, "ph.last": 3.1, "end": 0.2 }  { "O.184": 6.2, "L.valley_onward.gd": 6.2, "BD.382": 15.4, "VB.841": 16.9, "V.1241": 17.0, "L.valley_places.gd": 19.1 }
WAKEPART f44 27 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 25.4, "before_physics": 0.1, "ph.first": 0.0, "ph.last": 1.5, "end": 0.2 }  { "L.town_life.gd": 10.8 }
WAKEPART longest 136 at frame 19 of 75
WAKEPART --- open
WAKEPART f15 42 ms  card true laid true jump false  { "pr.first": 0.0, "pr.last": 39.9, "before_physics": 0.1, "ph.first": 0.0, "ph.last": 0.0, "end": 2.5 }  {  }
WAKEPART f19 54 ms  card false laid true jump false  { "pr.first": 0.2, "pr.last": 48.6, "before_physics": 1.4, "ph.first": 0.0, "ph.last": 3.8, "end": 0.2 }  {  }
WAKEPART f20 102 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 94.7, "before_physics": 0.5, "ph.first": 0.0, "ph.last": 6.5, "end": 0.2 }  { "BD.382": 12.7, "VB.841": 65.6, "V.1241": 65.8, "L.valley_places.gd": 68.2 }
WAKEPART f21 40 ms  card false laid true jump false  { "pr.first": 0.1, "pr.last": 35.5, "before_physics": 0.5, "ph.first": 0.0, "ph.last": 4.2, "end": 0.2 }  { "L.town_life.gd": 13.0 }
WAKEPART f27 35 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 32.5, "before_physics": 0.2, "ph.first": 0.0, "ph.last": 1.7, "end": 0.2 }  { "S.154": 14.0, "L.valley_open_sky.gd": 14.4, "W.178": 5.7, "L.road_life.gd": 5.7 }
WAKEPART f54 41 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 37.5, "before_physics": 0.3, "ph.first": 0.0, "ph.last": 3.1, "end": 0.2 }  { "BD.382": 15.7, "VB.841": 16.6, "V.1241": 16.8, "L.valley_places.gd": 17.5 }
WAKEPART f58 62 ms  card false laid true jump false  { "pr.first": 0.0, "pr.last": 27.7, "before_physics": 29.2, "ph.first": 0.0, "ph.last": 4.9, "end": 0.2 }  { "L.town_life.gd": 12.4 }
WAKEPART longest 102 at frame 20 of 75
```
