# Result 1223_145923_look-compass-b (final, 15:12 UTC, by GT8)
- branch: claude/prod-ui-compass-one@6fe9ba0c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_cartography_integrated | 0 | 70 | 0 | 0 |
| test_first_look | 0 | 180 | 0 | 1 |
| test_settlement_reasons | 0 | 181 | 0 | 1 |
| test_voice_slips | 0 | 204 | 0 | 1 |

**test_cartography_integrated** (rc=0, 70 s)
```
=== CARTOGRAPHY GATE SUMMARY: 21 passed, 0 failed (22709 ms) -> PASS ===
```

**test_first_look** (rc=0, 180 s)
```
FIRST_LOOK_SUMMARY: passed=15 failed=0
```

**test_settlement_reasons** (rc=0, 181 s)
```
SETTLEMENT REASONS: PASS (53 passed, 0 failed)
SUMMARY 53/53
```

**test_voice_slips** (rc=0, 204 s)
```
PASS VS6 0 SCRIPT ERRORs
```

4 of 4 green.


