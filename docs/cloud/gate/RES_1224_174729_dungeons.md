# Result 1224_174729_dungeons (final, 22:49 UTC, by GT8)
- branch: claude/prod-hands-ladders@9a5358f8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| byhand_drowned_choir | PASS | 0 | 399 | 0 | 0 |
| byhand_s4_ | PASS | 0 | 406 | 0 | 0 |
| byhand_widows_light | PASS | 0 | 239 | 0 | 0 |
| test_barrow_keeps_him | PASS | 0 | 567 | 0 | 1 |
| test_barrow_mouth | PASS | 0 | 243 | 0 | 1 |
| test_every_script_loads | PASS | 0 | 158 | 0 | 0 |

**byhand_drowned_choir** (rc=0, 399 s)
```
PASS lines: 19
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 19/19 PASS, 0 FAIL
```

**byhand_s4_** (rc=0, 406 s)
```
PASS lines: 22
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 22/22 PASS, 0 FAIL
```

**byhand_widows_light** (rc=0, 239 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

**test_barrow_keeps_him** (rc=0, 567 s)
```
SUMMARY: 4/4 PASS, 0 FAIL
```

**test_barrow_mouth** (rc=0, 243 s)
```
SUMMARY test_barrow_mouth: 5 passed, 0 failed
```

**test_every_script_loads** (rc=0, 158 s)
```
```

The suites not listed were not begun: 1224_180637_dungeons drops them for the newer commit 162dd335.
The parts by hand have REALM_PZ_QUICK=1 beside REALM_PZ_ONLY: the named places are played whole, only the building of the other valleys is left out.

