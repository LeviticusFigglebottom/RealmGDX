# Result 1231_195457_motion-cloak3-p4_gt5 (partial, 20:04 UTC, by GT5; 2 of 3)
- taken by GT5, 2026-12-31 19:58 UTC
- branch: claude/prod-motion-cloak-p4 @ ff285d00; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_cloak_falls | **red** (exit 1) | 86 | 3.4 | 0 | 0 |
| test_cloak_statures | PASS | 131 | 3.5 | 0 | 0 |

Still to come: test_cloak_rider

### test_cloak_falls: failing lines
```
  [FAIL] CF7 cloak, walk: it slants 17 degrees, its last link 1 more than its first; the hem swings 105 mm
  [FAIL] CF7 mail+cloak, walk: it slants 17 degrees, its last link 1 more than its first; the hem swings 105 mm
```
