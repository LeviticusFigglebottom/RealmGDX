# Result 1225_153322_weapons-slopesJ1_gt3 (part, 2 to come, 16:06 UTC, by GT3)
- branch: claude/prod-living-waters @ 522eac8cd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_every_script_loads, test_post_feet.the_jetty_by_its_name.** Whoever takes one of these: name it in your RES file, and it leaves this list.

2 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: test_old_jetty

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_craft_cache_roundtrip | PASS | 92 | 3.3 | 2 |
| test_old_jetty | PASS | 259 | 4.0 | 2 |
| test_post_feet | **red** | 218 | 3.0 | 1 |

test_post_feet:
```
SCRIPT ERROR: Invalid access to property or key 'jetty' on a base object of type 'Dictionary'.
```
