# Result 1225_023705_weapons_gt3 (final, 02:43 UTC, by GT3)
- branch: claude/prod-weapons-near @ 7534330be; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_near_miss on 7534330b: 29 of 31, and the leap is cured.** The most the shot rises for a tenth of a degree is 0.42 (fp) and 0.38 (tp) now, against 10.28 and 8.74 on ba217282; allowed are 0.7. ND2 in first person and the javelin are green again too.

The two rows left, ND4 fp and tp, fail on the count of trunks alone: the row wants at most 4 steps that are a trunk's, and there are 8 and 7. On this ground more trunks stand in the sweep than where the limit was set. Raise it, or turn the sweep to a side with fewer trees; the shot itself does as it should.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_near_miss

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_near_miss | **red** | 143 | 3.9 | 2 |

test_near_miss:
```
  [FAIL] ND4 fp: from its back out to the open the shot rises from 3.1 to 13.7 degrees over the look, by no more than 0.42 for a tenth of a degree (at 7.8; 8 steps are trunks')
  [FAIL] ND4 tp: from its back out to the open the shot rises from 3.8 to 13.7 degrees over the look, by no more than 0.38 for a tenth of a degree (at 5.6; 7 steps are trunks')
```
