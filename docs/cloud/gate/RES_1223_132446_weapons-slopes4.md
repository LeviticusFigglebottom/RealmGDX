# Result 1223_132446_weapons-slopes4 (part, 10 to come, 13:32 UTC, by GT8)
- branch: claude/prod-slopes-keep@5f029402; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_valley_mounts | 2 | 272 | 0 | 2 |

**test_valley_mounts** (rc=2, 272 s)
```
  [FAIL] STABLE :: at Belorgard's edge (25 to 60 m from the crossroads) by a road (rail within 8 m of the road's edge) — 46.5 m out, road 8.3 m
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 102.6 us, idle 5.2 us, live average 170.4 us
SUMMARY 110/112
```


