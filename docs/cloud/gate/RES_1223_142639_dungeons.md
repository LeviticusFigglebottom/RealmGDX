# Result 1223_142639_dungeons (part, 19 to come, 16:13 UTC, by GT8)
- branch: claude/prod-moments-one@7ebcd06d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| moments_spire | 1 | 108 | 0 | 0 |
| op_lint | 0 | 83 | 0 | 0 |

**moments_spire** (rc=1, 108 s)
```
  [FAIL] MO2 spire: staged in 6 of 6 levels, new faults of the walk ["hold 1: UNREACHABLE_ROOM:L2R00", "hold 1: UNREACHABLE_ROOM:L2R01", "hold 1: UNREACHABLE_ROOM:L2R02", "hold 1: UNREACHABLE_HERO_ROOM:(484, 24, 584)", "hold 1: UNREACHABLE_LINK:K02@(115, 48, 660)", "hold 1: UNREACHABLE_LINK:K03@(484, 24, 584)", "hold 1: UNREACHABLE_POINT:boss@(484, 26, 584)", "hold 1: UNREACHABLE_POINT:key:lock0@(81, 24, 444)", "hold 1: UNREACHABLE_POINT:lock:lock0@(367, 24, 593)", "hold 1: UNREACHABLE_POINT:mech:m_shortcut@(484, 24, 584)", "hold 1: UNREACHABLE_POINT:reward:1@(484, 24, 584)", "hold 1: STAIR_FOOT_UNREACHABLE:K02:spiral_up", "hold 1: STAIR_TOP_UNREACHABLE:K02:spiral_up"], no room in []
  [PASS] MO30 spire: nothing of it stands on a stair, on a bridge or before a door []; planted, one that does is found: true, on a bridge 0 of 0
SUMMARY test_site_moments: 3 passed, 1 failed
```

**op_lint** (rc=0, 83 s)
```
```

Run on claude/prod-moments-one 7ebcd06d, as the text asks; one process a kind, `--seeds=2`.


