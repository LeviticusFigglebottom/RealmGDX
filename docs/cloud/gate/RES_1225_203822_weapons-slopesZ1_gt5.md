# Result 1225_203822_weapons-slopesZ1_gt5 (final, 22:00 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-25 21:57 UTC
- branch: claude/prod-living-waters @ 8f9047e5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_region_callers | **red** (exit 1) | 108 | 3.8 | 0 | 0 |

### test_region_callers: failing lines
```
FAIL at 3641 points of Belorgard's north-west quarter: 284 lie in the reach's water and answer its surface (0 wrong; 124 of them too deep to walk now), the other 3357 answer as with the region off (56 changed)
```

## Notes
- One row red, and better than before: of the places in the reach's water none is told wrong any more (285 of 340 before, 0 of 284 now). What is left: 56 places fewer count as the reach's water (340 before, 284 now) and exactly 56 places outside it now answer otherwise than with the region off. So these are most likely the same 56, at the reach's edge (by the numbers; the log names no places). Everything else passes.
