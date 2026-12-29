# Result 1229_204725_slopes-bars_gt5 (final, 21:07 UTC, by GT5; 9 of 9)
- taken by GT5, 2026-12-29 20:54 UTC
- branch: claude/prod-slopes-r29 @ 02cf2d38; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_rock_in_country | **red** (exit 1) | 238 | 4.3 | 0 | 1 |
| test_rock_body | PASS | 40 | 2.9 | 0 | 0 |
| test_rock_bars | PASS | 217 | 4.1 | 0 | 1 |
| test_falls_rim | PASS | 119 | 4.0 | 0 | 1 |
| test_every_script_loads | PASS | 145 | 2.9 | 0 | 0 |
| test_horse_ride | PASS | 47 | 2.9 | 0 | 1 |
| test_nature | PASS | 161 | 5.7 | 0 | 0 |
| test_herds_unseen | PASS | 59 | 2.9 | 0 | 0 |
| test_horse_river | PASS | 133 | 4.1 | 0 | 1 |



### test_rock_in_country: failing lines
```
FAIL RC1 7929 corners of beds within 60 m of the hill, 1 where no block can reach (0.90 m over the ground at the most, 3.66 m under it); planted, twice as high: 7883
test_rock_in_country: 1 FAILED
```
