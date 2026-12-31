# Result 1231_192004_people-menu2-p4_gt6 (complete, by GT6)
- branch: claude/prod-people-p4-menu @ 2acc5f7c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_talk_menu, test_talk_scenes, test_talk_named, test_martas_room, 19:21 UTC. **What is not named here is free.**

test_talk_named and test_talk_scenes run on the newer 5ac03a81 (1231_192558_people-named2-p4); test_martas_room goes there too.

**test_talk_menu on 2acc5f7c: all 23 checks green** (443 s; 116 talks, 1043 pages).
The "18 rows at most" in its summary is the planted page with the rule switched off; no real page passed six (MU1). The count leaves the planted page in, which reads worse than it is.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_menu | 2acc5f7c | pass | 443 | 5.7 | 0 |
| test_martas_room | 5ac03a81 | pass | 167 | 6.2 | 0 |

