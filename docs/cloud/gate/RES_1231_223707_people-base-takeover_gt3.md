# Result 1231_223707_people-base-takeover_gt3 (FINAL, 23:24 UTC, by GT3)
- branch: claude/cloud-au-p4 @ fab4e31a8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Known already, before this run: TA01 is an OLD row**, the same numbers [1223, 14, 1209, 24, 1200] on 86ae59887d and 6cde8006 (RES_1229_222413_lead-core_gt8) and on claude/prod-quests-p4 e44b3e04c (RES_1231_220719_quests-hh_gt3, where the twelve other rows are green). The run on plain fab4e31a8e follows.

**Seen on plain fab4e31a8e too: `CHECK FAIL TA01 ... [1223, 14, 1209, 24, 1200]`, the same numbers. The row is the base's, no lane's of this round.** The other twelve rows are green on the base.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_take_over_anyone | **red** | 255 | 4.8 | 2 |

test_take_over_anyone:
```
CHECK FAIL TA01 the pages hold the whole town once and go round; looking changes nothing [1223, 14, 1209, 24, 1200]
TEST take_over_anyone FAIL (13 checks, 1 failed)
```
