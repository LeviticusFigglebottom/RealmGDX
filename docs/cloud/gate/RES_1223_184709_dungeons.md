# Result 1223_184709_dungeons (final, 19:29 UTC, by GT8)
- branch: claude/prod-puzzles-by-hand@a78b5417; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| byhand_s7_ | 0 | 314 | 0 | 0 |
| byhand_s8_ | 0 | 265 | 0 | 0 |
| byhand_s9_ | 0 | 350 | 0 | 0 |

**byhand_s7_** (rc=0, 314 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

**byhand_s8_** (rc=0, 265 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

**byhand_s9_** (rc=0, 350 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

The test as pushed, with REALM_PZ_QUICK=1 beside REALM_PZ_ONLY, so that each part builds seed 1 and its own only; PH0 to PH5 stand on those. It comes after the playtest round (lead, 13:23 ET).

s7_, s8_, s9_ green, 21 of 21 each. Final.


