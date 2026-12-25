# Result 1225_104936_perf-horse2_gt4 (part, 11:23 UTC, 1 to come)
- branch: claude/prod-perf-mounts; run on 6af7c4f1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 3 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_horse_ride | - | PASS | 59 | 2.9 | 0 | - | 6af7c4f1 |
| test_every_script_loads | - | PASS | 162 | 3.1 | 0 | - | 6af7c4f1 |
| test_horse_asks | - | PASS | 44 | 2.9 | 0 | - | 6af7c4f1 |

test_horse_ride, the lines asked for:
```
  [PASS] PERF :: a ridden tick costs under 100 us — 35.3 us
```

To come: test_valley_mounts
