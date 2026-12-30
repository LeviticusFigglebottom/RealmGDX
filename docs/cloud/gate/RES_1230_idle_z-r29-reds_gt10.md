# Result 1230_idle_z-r29-reds_gt10 (part, 6 to come, by GT10)
- branch: claude/cloud-z-r29 @ 110e3c59; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 suites green, 0 red at the first run, 6 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Nobody asked for this: with the queue empty GT10 runs the reds of its rows of 1229_222413_lead-core on the newest cloud-z-r29 (110e3c59cd, 121 commits later, the second round in it).** So the lead sees which of them the round has cured. Any request goes before it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 110e3c59 | pass | 118 | 3.2 | 0 |
| test_town_plans | 110e3c59 | pass | 36 | 3.2 | 0 |

