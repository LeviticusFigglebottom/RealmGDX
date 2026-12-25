# Result 1225_172959_perf-closing_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-perf-orphans @ 9a202aef; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 0 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 17:35 UTC, whole, three runs.** An import comes first.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 9a202aef | pass | 163 | 3.2 | 0 |
| test_closed_in_the_valley | 9a202aef | pass | 443 | 7.2 | 0 |

