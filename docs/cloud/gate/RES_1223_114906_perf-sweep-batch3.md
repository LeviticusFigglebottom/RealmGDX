# Result 1223_114906_perf-sweep-batch3 (final, 14:01 UTC, by GT5; 11 of 11)
- taken by GT5, 2026-12-23 11:49 UTC
- branch: claude/pc-one-batch3 @ f4168316; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_region_sweep | **red** (exit 1) | 399 | 3.8 | 0 | 0 |
| test_region_sweep_on_9f1d60db6 | **red** (exit 1) | 372 | 3.7 | 0 | 0 |
| test_region_sweep_on_022f03905 | PASS | 296 | 2.8 | 0 | 0 |
| test_region_sweep_alone | **red** (exit 1) | 317 | 3.8 | 0 | 0 |
| test_region_sweep_on_10e2deb5c | **red** (exit 1) | 341 | 3.7 | 0 | 0 |
| test_region_sweep_on_ce0dafb82 | **red** (exit 1) | 308 | 2.8 | 0 | 0 |
| test_region_sweep_on_dffc4183a | **red** (exit 1) | 394 | 2.8 | 0 | 0 |
| test_region_sweep_on_b6d58511c | PASS | 308 | 2.8 | 0 | 0 |
| test_region_sweep_on_926930d8c | **red** (exit 1) | 330 | 2.8 | 0 | 0 |
| test_region_sweep_on_93782f984 | **red** (exit 1) | 282 | 2.8 | 0 | 0 |
| test_region_sweep_on_3ac903a3a | PASS | 339 | 2.7 | 0 | 0 |



### test_region_sweep: 1 lines
```
ok   static memory is back where it began: 2130 MB before, 2637 MB at the peak of the sweep, 2168 MB after
```

### test_region_sweep: failing lines
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 321 looks (47 misses) and so was the ground 250 m ahead (159 misses)
FAIL corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 452 looks (3 misses) and so was the ground 250 m ahead (152 misses)
REGION SWEEP: 2 FAILED
```

### test_region_sweep_on_9f1d60db6: 1 lines
```
ok   static memory is back where it began: 2130 MB before, 2675 MB at the peak of the sweep, 2169 MB after
```

### test_region_sweep_on_9f1d60db6: failing lines
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 320 looks (31 misses) and so was the ground 250 m ahead (159 misses)
FAIL corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 453 looks (0 misses) and so was the ground 250 m ahead (38 misses)
REGION SWEEP: 2 FAILED
```

### test_region_sweep_on_022f03905: 1 lines
```
ok   static memory is back where it began: 1151 MB before, 1622 MB at the peak of the sweep, 1194 MB after
```

### test_region_sweep_alone: 1 lines
```
ok   static memory is back where it began: 2130 MB before, 2679 MB at the peak of the sweep, 2170 MB after
```

### test_region_sweep_alone: failing lines
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 321 looks (38 misses) and so was the ground 250 m ahead (151 misses)
FAIL corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 454 looks (0 misses) and so was the ground 250 m ahead (39 misses)
REGION SWEEP: 2 FAILED
```

### test_region_sweep_on_10e2deb5c: 1 lines
```
ok   static memory is back where it began: 2129 MB before, 2657 MB at the peak of the sweep, 2170 MB after
```

### test_region_sweep_on_10e2deb5c: failing lines
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 321 looks (17 misses) and so was the ground 250 m ahead (163 misses)
FAIL corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 454 looks (0 misses) and so was the ground 250 m ahead (99 misses)
REGION SWEEP: 2 FAILED
```

### test_region_sweep_on_ce0dafb82: 1 lines
```
FAIL static memory is back where it began: 1170 MB before, 1709 MB at the peak of the sweep, 1230 MB after
```

### test_region_sweep_on_ce0dafb82: failing lines
```
FAIL static memory is back where it began: 1170 MB before, 1709 MB at the peak of the sweep, 1230 MB after
REGION SWEEP: 1 FAILED
```

### test_region_sweep_on_dffc4183a: 1 lines
```
FAIL static memory is back where it began: 1232 MB before, 1765 MB at the peak of the sweep, 1293 MB after
```

### test_region_sweep_on_dffc4183a: failing lines
```
FAIL static memory is back where it began: 1232 MB before, 1765 MB at the peak of the sweep, 1293 MB after
REGION SWEEP: 1 FAILED
```

### test_region_sweep_on_b6d58511c: 1 lines
```
ok   static memory is back where it began: 1151 MB before, 1623 MB at the peak of the sweep, 1193 MB after
```

### test_region_sweep_on_926930d8c: 1 lines
```
FAIL static memory is back where it began: 1169 MB before, 1700 MB at the peak of the sweep, 1229 MB after
```

### test_region_sweep_on_926930d8c: failing lines
```
FAIL static memory is back where it began: 1169 MB before, 1700 MB at the peak of the sweep, 1229 MB after
REGION SWEEP: 1 FAILED
```

### test_region_sweep_on_93782f984: 1 lines
```
FAIL static memory is back where it began: 1169 MB before, 1706 MB at the peak of the sweep, 1229 MB after
```

### test_region_sweep_on_93782f984: failing lines
```
FAIL static memory is back where it began: 1169 MB before, 1706 MB at the peak of the sweep, 1229 MB after
REGION SWEEP: 1 FAILED
```

### test_region_sweep_on_3ac903a3a: 1 lines
```
ok   static memory is back where it began: 1151 MB before, 1620 MB at the peak of the sweep, 1193 MB after
```

## Notes
- Batch 3 (f4168316), first run: static memory 2130 MB before, 2637 at the peak, 2168 after: +38, so that row is green, **but the start is about 900 MB higher than on batch 1 (1232)**. The two reds are the ground coming late (47 and 159 looks missed; slowest block job 7.1 s, 0.75 s on f00b14e8). An import and two other jobs ran beside it, so the misses may be load: it runs once more alone on the box.
- **So far, before / peak / after in MB: claude/one (022f0390) 1151 / 1622 / 1194 (+43, green); batch 1 (5bd352fb) 1232 / 1758 / 1293 (+61, red); batch 2 (9f1d60db) 2130 / 2675 / 2169 (+39); batch 3 (f4168316) 2130 / 2637 / 2168 (+38). Two things, then: batch 1 brings the 18 MB more that are left; batch 2 brings about 900 MB more at the start and late ground (31 and 159 looks missed, slowest block 4.4 s). claude/one ran beside the batch 2 run and missed none, so it is not only load.** GT5 looks for the merge of batch 2 that brings it.
- **Batch 3 ALONE on the box: the same reds, so it is not load.** 2130 / 2679 / 2170 MB (+40, green); east to west 38 looks without ground under the focus and 151 without it 250 m ahead, slowest block job 3.6 s. 10e2deb5c (batch 2 with the natural slopes and their caches, without fauna and music) runs now.
- **Found: the merge of the natural slopes (9037f89c, claude/look-slopes-wip eebbc761) brings the late ground and the 900 MB.** 10e2deb5c, which has batch 1, that merge, its DLLs and its caches and nothing else, reads 2129 / 2657 / 2170 MB, 17 looks without ground under the focus, 163 without it 250 m ahead, slowest block job 3.7 s; batch 1 without it 1232 MB, 0 and 0 misses. Fauna and music are not it. Still to come: test_region_sweep_on_3ac903a3a, test_region_sweep_on_93782f984, test_region_sweep_on_926930d8c, test_region_sweep_on_b6d58511c, which merge of batch 1 brings its +18 MB (ce0dafb82 and dffc4183a, before and after the ways a cart can go).
- The +61 MB is not the ways a cart can go: ce0dafb82, the merge before them, has it already (1170 / 1709 / 1230); dffc4183a, with them, 1232 / 1765 / 1293 (they add 62 MB at the start, which stay). GT5 goes on back: b6d58511 (claude/pc-one-trial, where batch 1 begins) and 926930d8c (with savecopy and crowns).
- b6d58511 (claude/pc-one-trial) is green: 1151 MB before, 1623 MB at the peak of the sweep, 1193 MB after. So the +18 MB comes with one of five merges: 3ac903a3 savecopy, 926930d8 crowns, 2bdbfca1 prompt, 93782f98 saddle-alone, ce0dafb8 wide bodies; 926930d8 runs.
- **Found: the +18 MB is the crowns' (926930d8, merge of claude/prod-weapons-crowns bf9fac18: a shot flies through a tree's crown).** The merge before it, 3ac903a3, is green: 1151 / 1620 / 1193 (+42); with it 1169 / 1700 / 1229 (+60). It touches voxel_flora_bank.gd, fine_flora.gd, fine_mesh.gd: shapes made on the first ride past a kind of tree and kept. The first visit does not see every kind, so this may be a store that fills once and not a leak; a second sweep in one process would tell. It passes the limit (48) by 12 MB.
