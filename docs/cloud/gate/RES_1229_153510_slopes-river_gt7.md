# RES 1229_153510_slopes-river_gt7
- **FINAL**, GT7, 2026-12-30 11:47 UTC. claude/prod-living-waters **8f9047e5a**. **Taken by GT7, 16:15 UTC: test_region_callers**; its extensions are being built.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- The 56 changed points lie in x -87.87 to -77.37, z -255.6 to -185.1. Against the region off, the water answer differs at 56, the level at 56, walkable at 0. No point of the reach itself answers wrong (0 of 284). Every eighth line of the test:
    - changed at (-87.13, -237.39): water 14.9062442289978 (was -inf), level 15.2 (was -1.6), walkable true (was true)
    - changed at (-86.37, -251.1): water 18.1264819116277 (was -inf), level 18.05 (was -1.6), walkable true (was true)
    - changed at (-84.87, -245.1): water 16.3854424252806 (was -inf), level 16.3 (was -1.6), walkable true (was true)
    - changed at (-77.37, -240.6): water 15.4978655478834 (was -inf), level 15.7 (was -1.6), walkable true (was true)
    - changed at (-86.37, -234.6): water 14.2111285490227 (was -inf), level 13.95 (was -1.6), walkable true (was true)
    - changed at (-77.37, -221.1): water 12.7238452290644 (was -inf), level 12.7 (was -1.6), walkable true (was true)
    - changed at (-86.37, -191.1): water 11.8423311193185 (was -inf), level 11.8 (was -1.6), walkable true (was true)
- GT4 ran it in the same minutes (RES_..._gt4.md); red there too.

## Red
- `test_region_callers` rc 1, 98 s, 0 SCRIPT ERROR, peak 3856 MB, 1 beside at start
    - FAIL at 3641 points of Belorgard's north-west quarter: 284 lie in the reach's water and answer its surface (0 wrong; 124 of them too deep to walk now), the other 3357 answer as with the region off (56 changed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
