# Result 1225_100021_motion-water7_gt6 (complete, by GT6)
- branch: claude/prod-motion-water @ 3a0f3bfa; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

taken by GT6, 10:03 UTC: test_n_water_e2e **once, as the second machine** (GT4 runs it once and has the other three). A third is still wanted.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_water_e2e | 3a0f3bfa | **FAIL** rc=1 | 2 | 0.0 | 1 |

**test_n_water_e2e** @ 3a0f3bfa (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Identifier "_JourneyKnobs" not declared in the current scope.
```

test_n_water_e2e @ 3a0f3bfa, lines asked for:
```
SCRIPT ERROR: Parse Error: Identifier "_JourneyKnobs" not declared in the current scope.
```
