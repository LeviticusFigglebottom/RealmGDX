# Result 1229_185119_slopes-walls2_gt5 (partial, 18:59 UTC, by GT5; 3 of 4)
- taken by GT5, 2026-12-29 18:54 UTC
- branch: claude/prod-slopes-r29 @ 4498dd1c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_rock_body | PASS | 41 | 2.9 | 0 | 0 |
| test_every_script_loads | PASS | 145 | 2.9 | 0 | 0 |
| test_rock_in_country | **red** (exit 1) | 223 | 4.2 | 0 | 1 |

Still to come: test_nature

### test_rock_in_country: failing lines
```
FAIL RC1 7569 corners of beds within 60 m of the hill, 1 where no block can reach (1.02 m over the ground at the most, 3.66 m under it); planted, twice as high: 7569
test_rock_in_country: 1 FAILED
```
