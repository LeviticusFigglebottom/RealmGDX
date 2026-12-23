# Result 1223_134112_weapons-slopes-base3 (complete, by GT6)
- branch: claude/cloud-z-trial5 @ 5bd352fb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 7

**test_valley_mounts on the base: 111 of 112. The one red is PERF, a timing row that flips with load here: ridden 168.8 us (under 100 wanted), idle 10.7 us (under 10), three other jobs beside. No verdict on it.** The STABLE row (rail within 8 m of the road), red on prod-slopes-keep 5f029402 and on pc-one-batch2 9f1d60db (GT7, 1223_132446), is green on this base.

**test_n_water_e2e is wholly green on this base; the six SADDLE rows that are red on prod-slopes-keep 5f029402 (GT7, 1223_132446: no lance strikes at the end of a gallop's run-up) are green on this base 5bd352fb:** the lance hits at 9.6 m/s, 0.04 m from his body, and costs her 31 stamina.
They are red on pc-one-batch2 9f1d60db as well, so the lance (and the STABLE row) was lost between 5bd352fb (batch 1) and batch 2, not in the slopes branch.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_water_e2e | 5bd352fb | pass | 358 | 3.3 | 0 |
| test_valley_mounts | 5bd352fb | **FAIL** rc=1 | 265 | 3.6 | 0 |
| test_valley_life | 5bd352fb | pass | 157 | 3.1 | 0 |
| test_z_belorgard_fit | 5bd352fb | pass | 820 | 3.0 | 0 |

**test_valley_mounts** @ 5bd352fb (rc=1, 265 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 168.8 us, idle 10.7 us, live average 175.5 us
SUMMARY 111/112
```
