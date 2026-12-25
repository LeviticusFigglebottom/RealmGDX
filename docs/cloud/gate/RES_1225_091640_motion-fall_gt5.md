# Result 1225_091640_motion-fall_gt5 (partial, 09:33 UTC, by GT5; 2 of 4)
- taken by GT5, 2026-12-25 09:18 UTC
- branch: claude/prod-motion-fall-save @ 5088f937; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 194 | 2.9 | 0 | 0 |
| test_defeat_frame | **red** (exit 1) | 486 | 4.4 | 0 | 2 |

Still to come: test_health_and_minute_the_plant_on_53c19c05, test_health_and_minute

### test_defeat_frame: failing lines
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 136 ms, clock 295 ms, an hour's step 0.1 ms]
```
