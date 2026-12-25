# Result 1225_153322_weapons-slopesJ1_gt3 (final, 16:08 UTC, by GT3)
- branch: claude/prod-living-waters @ 522eac8cd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_post_feet stops at its first question: the test looks for the jetty under the wrong name.** `Invalid access to property or key 'jetty'`, test_post_feet.gd:79: `at` is filled by `st["kind"]`, but ValleySitePlan._prop gives both the jetty and the bridge the kind "prop"; their names are in `st["type"]`. GT3 stopped the run.

**A copy with `String(st.get("type", st["kind"]))` (row `the_jetty_by_its_name`) judges, and the jetty is red on every ground, 0 to 4 alike:** `F1 ground 0: of 117 posts under the jetty 6 hang; the shallowest foot is 0.00 m in the ground`. F2 is green on all five (the bridge's piers 0.98 m in the ground at least), F3 (half posts: 85 of 117 named) and F4 too. So six post faces just touch the ground and do not go into it.

The other suites are green. There is no suite test_list_guard in this commit.

3 pass, 2 not; SCRIPT ERROR lines 1; leaks at exit: test_old_jetty

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_craft_cache_roundtrip | PASS | 92 | 3.3 | 2 |
| test_every_script_loads | PASS | 129 | 2.9 | 2 |
| test_old_jetty | PASS | 259 | 4.0 | 2 |
| test_post_feet | **red** | 218 | 3.0 | 1 |
| test_post_feet.the_jetty_by_its_name | **red** | 149 | 3.0 | 1 |

test_post_feet:
```
SCRIPT ERROR: Invalid access to property or key 'jetty' on a base object of type 'Dictionary'.
```

test_post_feet.the_jetty_by_its_name:
```
FAIL F1 ground 0: of 117 posts under the jetty 6 hang; the shallowest foot is 0.00 m in the ground
FAIL F1 ground 1: of 117 posts under the jetty 6 hang; the shallowest foot is 0.00 m in the ground
FAIL F1 ground 2: of 117 posts under the jetty 6 hang; the shallowest foot is 0.00 m in the ground
FAIL F1 ground 3: of 117 posts under the jetty 6 hang; the shallowest foot is 0.00 m in the ground
FAIL F1 ground 4: of 117 posts under the jetty 6 hang; the shallowest foot is 0.00 m in the ground
```
