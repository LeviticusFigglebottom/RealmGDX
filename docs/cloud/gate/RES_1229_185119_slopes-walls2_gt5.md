# Result 1229_185119_slopes-walls2_gt5 (final, 19:01 UTC, by GT5; 4 of 4)
- taken by GT5, 2026-12-29 18:54 UTC
- branch: claude/prod-slopes-r29 @ 4498dd1c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_rock_body | PASS | 41 | 2.9 | 0 | 0 |
| test_every_script_loads | PASS | 145 | 2.9 | 0 | 0 |
| test_rock_in_country | **red** (exit 1) | 223 | 4.2 | 0 | 1 |
| test_nature | PASS | 150 | 5.5 | 0 | 0 |



### test_rock_in_country: failing lines
```
FAIL RC1 7569 corners of beds within 60 m of the hill, 1 where no block can reach (1.02 m over the ground at the most, 3.66 m under it); planted, twice as high: 7569
test_rock_in_country: 1 FAILED
```

## Notes
- test_rock_in_country: mended but for one corner. 7569 corners of beds stand, 0 SCRIPT ERRORs (40,328 on 4e03d2bd). RC1 is red for 1 corner of the 7569, 3.66 m under the ground where the row allows 3.4; none is too high (1.02 m, 1.7 allowed). RC2 79 of 79 and RC3 green. A corner that deep is not seen by the player; whether the bed or the limit is wrong is the lane's to say.
