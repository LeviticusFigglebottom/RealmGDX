# Result 1223_133401_dungeons (final, 14:25 UTC, by GT8)
- branch: claude/prod-puzzles-by-hand@18e7a09f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| byhand_s1 | 1 | 1519 | 0 | 0 |
| byhand_s2 | 1 | 1132 | 0 | 0 |
| op_lint | 0 | 117 | 0 | 0 |

**byhand_s1** (rc=1, 1519 s)
```
PASS lines: 29, FAIL lines: 1
  [FAIL] PH1 1487 tangles, every one has a way on -- ["s3_site_1 pz0 counterweight_scales: a way of 6 steps ends unsolved in 1,1,0;-1;0", "s9_site_2 pz0 counterweight_scales: a way of 11 steps ends unsolved in 1,1,1,1,0;-1;0", "s10_site_3 pz1 counterweight_scales: a way of 11 steps ends unsolved in 1,1,1,0;-1;0"]
SUMMARY: 28/29 PASS, 1 FAIL
```

**byhand_s2** (rc=1, 1132 s)
```
PASS lines: 20, FAIL lines: 1
  [FAIL] PH1 1487 tangles, every one has a way on -- ["s3_site_1 pz0 counterweight_scales: a way of 6 steps ends unsolved in 1,1,0;-1;0", "s9_site_2 pz0 counterweight_scales: a way of 11 steps ends unsolved in 1,1,1,1,0;-1;0", "s10_site_3 pz1 counterweight_scales: a way of 11 steps ends unsolved in 1,1,1,0;-1;0"]
SUMMARY: 19/20 PASS, 1 FAIL
```

**op_lint** (rc=0, 117 s)
```
```

By hand in fifteen processes, one a REALM_PZ_ONLY word as offered. s1 and s2 are the test as pushed, so PH0 to PH5 stand in each of them. The other thirteen run PH6 only, from a copy that builds just the seed it plays (all twelve valleys take over ten minutes a process); the play itself is unchanged. test_site_dungeon_play with `--seeds 2`.

op_lint: 0 open operators. **PH1 is red: three tangles of `counterweight_scales` have no way on** (s3_site_1 pz0, s9_site_2 pz0, s10_site_3 pz1, whole line below): the way found ends unsolved, each time with "-1;0" left over. PH0 and PH2 to PH5 are green, and every place of seed 2 is played to its end.

**Replaced by 1223_142348 (fddef41d)**, which asks for all the rows again; the parts not begun here were dropped. Final as far as it goes.


