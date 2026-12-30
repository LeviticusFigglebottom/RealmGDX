# Result 1230_095349_slopes-b11callers_gt11b (whole, 10:11 UTC, by GT11's second session)
- branch: claude/prod-slopes-b11fix @ 7faf0982b4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 09:54 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_region_callers | 7faf0982b4 | RED | 86 | 4.1 | 0 | 0 | 2 |

### test_region_callers, run 1: RED (exit 1)
```
FAIL 56 points lie under the shore's skin beside it: 4 of them answer another surface, are deeper than 0.50 m or are no longer walked on (the deepest 0.65 m)
--- last lines
       material: same id 29.1%, same road / not-road class 100.0%
       field height span under 1 m x 1 m: mean 0.161, median 0.000, p95 0.500, p99 0.500, max 4.500 m
ok   design and field agree on 'on the road' at all but 0 of 93 road points
20 checks, 1 failed
```

Replaced by 1230_095919_slopes-b11callers2 (922ec6cb) while it ran; not repeated.
