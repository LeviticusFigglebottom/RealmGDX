# Result 1223_184903_dungeons (final, 19:14 UTC, by GT8)
- branch: claude/prod-puzzles-by-hand@a78b5417; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| byhand_s4_ | 0 | 352 | 0 | 0 |
| byhand_s6_ | 0 | 378 | 0 | 0 |

**byhand_s4_** (rc=0, 352 s)
```
PASS lines: 22
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 22/22 PASS, 0 FAIL
```

**byhand_s6_** (rc=0, 378 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

The test as pushed, with REALM_PZ_QUICK=1 beside REALM_PZ_ONLY, so that each part builds seed 1 and its own only; PH0 to PH5 stand on those. It comes after the playtest round (lead, 13:23 ET).

s5_ is answered on 936646bb in RES_1223_190843, as asked there; its part here was stopped.

s4_ 22 of 22, s6_ 21 of 21. Final.


