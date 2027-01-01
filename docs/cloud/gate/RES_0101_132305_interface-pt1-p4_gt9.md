# Result 0101_132305_interface-pt1-p4_gt9 (part, 3 to come, by GT9)
- branch: claude/prod-interface-p4 @ 857cab10; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

**Taken by GT9, 13:27 UTC, all on the branch's newest commit 857cab10, which holds the one asked for: test_map_country, test_every_script_loads, test_ten_screens_host, test_player_words.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_map_country | 857cab10 | **FAIL** rc=1 | 2 | 0.0 | 1 |

**test_map_country** @ 857cab10 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: There is already a variable named "named" declared in this scope.
```
