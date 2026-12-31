# Result 1231_184253_quests-a_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-quests-p4 @ ea5f3dfb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 0 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_orientation_never_sticks, test_orientation_save_and_multislot, test_dead_in_quests, test_onboarding_card_height, test_orientation_card_moves_on, 18:45 UTC. **What is not named here is free.**

18:54 UTC: test_dead_in_quests, test_onboarding_card_height and test_orientation_card_moves_on had not begun and run on the newer 704c14e9 (the commit of quests-d); the first two rows below are on ea5f3dfb.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_orientation_never_sticks | ea5f3dfb | pass | 52 | 3.5 | 0 |
| test_orientation_save_and_multislot | ea5f3dfb | pass | 60 | 3.5 | 0 |
| test_onboarding_card_height | ea5f3dfb | pass | 46 | 3.5 | 0 |

