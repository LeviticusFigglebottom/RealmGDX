# RES 1229_153510_slopes-river_gt7
- **FINAL**, GT7, 2026-12-29 16:20 UTC. claude/prod-living-waters **8f9047e5a**. **Taken by GT7, 16:15 UTC: test_region_callers**; its extensions are being built.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_region_callers` rc 1, 98 s, 0 SCRIPT ERROR, peak 3856 MB, 1 beside at start
    - FAIL at 3641 points of Belorgard's north-west quarter: 284 lie in the reach's water and answer its surface (0 wrong; 124 of them too deep to walk now), the other 3357 answer as with the region off (56 changed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
