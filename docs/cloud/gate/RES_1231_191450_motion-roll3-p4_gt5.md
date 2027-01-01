# Result 1231_191450_motion-roll3-p4_gt5 (FINAL, 00:21 UTC, by GT5; 6 of 7)
- taken by GT5, 2026-12-31 19:46 UTC
- branch: claude/prod-motion-roll-p4 @ 622eedda; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_combat_sys | PASS | 62 | 3.3 | 0 | 0 |
| test_relaxed_no_cost | PASS | 60 | 3.4 | 0 | 0 |
| test_barrow_no_standstill | PASS | 160 | 4.5 | 0 | 0 |
| test_aldric_sweep | PASS | 279 | 4.5 | 0 | 0 |
| test_n_fights_e2e | **no end** (cut at 4200 s) | 4200 | 5.5 | 0 | 0 |
| test_n_fights_e2e_part_crag | PASS | 300 | 4.7 | 0 | 1 |



### test_n_fights_e2e: failing lines
```
  [FAIL] PARLEY :: on the path up the camp's men see him (they come) -- 0 roused
  [FAIL] CAMP :: planted: without the fight's rule its words ("Creep up on the outlaws' camp") stand there
```

## Notes
- test_n_fights_e2e: cut at 70 minutes while it looked for toll-takers on the road, which is the test's own search and known to swing (GT3, GT10, GT14): no verdict on that part. Before it 21 rows were green and two red that nobody else's page has: PARLEY (on the path up the camp's men see him: 0 roused) and CAMP planted. That part alone (N_FIGHTS_ONLY=crag) runs again on 622eedda and once on batch 11.
- The part crag without the roll runs on claude/cloud-z-p4 55760a88 instead (0101_001338_motion-parley-p4).
- The part crag without the roll runs on claude/cloud-z-p4 55760a88 (0101_001338_motion-parley-p4), not on batch 11.
