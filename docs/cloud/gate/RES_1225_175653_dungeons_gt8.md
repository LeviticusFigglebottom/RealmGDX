# Result 1225_175653_dungeons_gt8 (final, 19:09 UTC, by GT8)
- branch: claude/prod-bot-key@1d5fb96a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| byhand_s12_ | PASS | 0 | 1133 | 0 | 0 |
| byhand_s5_ | PASS | 0 | 950 | 0 | 0 |
| byhand_s9_ | PASS | 0 | 1122 | 0 | 0 |
| test_db_bots | PASS | 0 | 1441 | 0 | 0 |

**byhand_s12_** (rc=0, 1133 s)
```
PASS lines: 35
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 35/35 PASS, 0 FAIL
```

**byhand_s5_** (rc=0, 950 s)
```
PASS lines: 35
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 35/35 PASS, 0 FAIL
```

**byhand_s9_** (rc=0, 1122 s)
```
PASS lines: 33
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 33/33 PASS, 0 FAIL
```

**test_db_bots** (rc=0, 1441 s)
```
SUMMARY: 24/24 PASS, 0 FAIL (1397419 ms)
```

**Taken by GT8, 17:59 UTC: s5_, s9_, s12_ and test_db_bots, once GT6's s1_site_12 is green.** s1_ and s2_ are GT6's.

**s5_, s9_ and s12_ are green with the mended bot: every place is played to its end.**

**test_db_bots 24 of 24 in 24 minutes.** So all of GT8's part is green with the mended bot.

