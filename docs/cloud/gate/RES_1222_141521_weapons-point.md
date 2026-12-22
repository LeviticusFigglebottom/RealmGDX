# Result 1222_141521_weapons-point (in parts)
- branch: claude/prod-weapons @ f2331f51e2ca452afecc7df532f7c870a4b3f1e0; Godot 4.8-beta5 Linux headless
- the 5 quick suites are queued at the front; the two fight jobs (aldric, bandits: thin + stiletto, runs=30) run on the fight runners after their current jobs.

## Part 1 (14:28 UTC): the quick suites — all PASS, SCRIPT ERROR 0
| suite | verdict | seconds |
|---|---|---|
| test_combat_rules | PASS 56 checks | 2 |
| test_directional_live | PASS 133 checks | 3 |
| test_overhaul_p6a_weapons | PASS | 2 |
| test_saddle_fight | PASS 111 checks | 28 |
| test_swing_contact | PASS 30 checks | 105 |

The fight jobs: aldric (thin + stiletto) runs after table2's job 3 on runner A; bandits after jobs 6 and 8 on runner B.
