# Result 1225_153322_weapons-slopesJ1_gt10 (complete, by GT10)
- branch: claude/prod-living-waters @ 522eac8c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 1

**Taken by GT10, 15:40 UTC, whole, five runs.** An import comes first.

**test_list_guard: pass** (it is Python, tools/ci/test_list_guard/test_list_guard.py: 868 rows, 0 findings; not in the table).

**test_post_feet: red, and it can not end:** SCRIPT ERROR "Invalid access to property or key 'jetty' on a base object of type 'Dictionary'" at test_post_feet.gd:79 in _run; after that nothing quits the game. I ended it by hand after 1191 s (the rc -15 in the table is that). The same kind of fault as in test_quarter_edge on 3f3a2b40 ('open', line 204). The other suites are green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_post_feet | 522eac8c | **FAIL** rc=-15 | 1191 | 3.1 | 1 |
| test_old_jetty [--fixed-fps 60] | 522eac8c | pass | 219 | 4.1 | 0 |
| test_craft_cache_roundtrip | 522eac8c | pass | 62 | 3.2 | 0 |
| test_every_script_loads | 522eac8c | pass | 116 | 3.0 | 0 |

**test_post_feet** @ 522eac8c (rc=-15, 1191 s)
```
SCRIPT ERROR: Invalid access to property or key 'jetty' on a base object of type 'Dictionary'.
```
