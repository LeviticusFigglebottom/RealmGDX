# Result 1230_133514_perf-wake8_gt3 (part, 1 to come, 14:12 UTC, by GT3)
- branch: claude/prod-perf-wake @ 4e2cfed9b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_every_script_loads.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_defeat_frame: green alone, DF3 cpu 69 ms, clock 70 ms** (longest of the defeat and the wake, limit 100). Its first run had two jobs beside it and said cpu 112 ms: a full box, not this commit.
**test_key_as_told KT5: open, its repeat comes next.** One of 102 spots, 5.5 m from the bar: no words on the HUD, and E opened a talk (window false, talk false -> true, true). test_every_script_loads is still mine too.


2 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_key_as_told, test_key_as_told.again

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_defeat_frame | **red** | 356 | 4.8 | 1 |
| test_defeat_frame.alone | PASS | 311 | 0 | 0 |
| test_key_as_told | **red** | 500 | 4.8 | 1 |
| test_key_as_told.again | PASS | 552 | 4.8 | 2 |

test_defeat_frame:
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 112 ms, clock 168 ms, an hour's step 0.1 ms]
```

test_key_as_told:
```
  [FAIL] [KT5] the old uses: where the HUD is empty E changes nothing (102 such spots)  [1 bad: 5.5 m from the bar: 1040760 min, 113 copper, 1 nights, window false, talk false, mounted false, below false -> 1040760 min, 113 copper, 1 nights, window true, talk true, mounted false, below false]
```
