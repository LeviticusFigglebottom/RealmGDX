# Result 0101_000608_perf-card_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-perf-p4 @ 08742dcd; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 0 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_card_keeps_keys, test_journey_card, test_sleep_frame, test_defeat_frame, 00:06 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_card_keeps_keys | 08742dcd | pass | 38 | 3.3 | 0 |
| test_journey_card | 08742dcd | pass | 145 | 5.1 | 0 |

