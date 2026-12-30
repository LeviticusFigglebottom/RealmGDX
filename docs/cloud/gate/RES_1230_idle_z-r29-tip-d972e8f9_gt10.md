# Result 1230_idle_z-r29-tip-d972e8f9_gt10 (part, 2 to come, by GT10)
- branch: claude/cloud-z-r29 @ d972e8f9; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 suites green, 1 red at the first run, 2 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Nobody asked for this; any request goes before it.** A second box for the last tests of the last candidate, d972e8f90c (the kneeler and the tankard in it), 14:39 UTC: test_killing_in_the_hall, test_town_dead, test_struck_people, test_first_evening_hall, test_first_evening_keys. Z and GT8 run them too.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_killing_in_the_hall | d972e8f9 | pass | 461 | 5.0 | 0 |
| test_town_dead | d972e8f9 | pass | 160 | 4.6 | 0 |
| test_struck_people | d972e8f9 | **FAIL** rc=1 | 162 | 4.6 | 0 |
| test_struck_people (once more) | d972e8f9 | pass | 166 | 4.7 | 0 |

**test_struck_people** @ d972e8f9 (rc=1, 162 s)
```
FAIL SP3 locked on, the first blow lands  [[1.0, "resident:2862268188163151793", "idle", true, 1.32186424732208, { "hit": false, "skill_reach_add_m": 0.12, "reach_m": 1.92, "arc_deg": 140.0, "lunge_m": 0.3, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "" }]]
```
