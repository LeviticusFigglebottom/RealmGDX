# Result 1222_175631_dungeons (part 1: data_tools; the suites follow on the newer b2ff1c09, after the lead's core run)
- branch: claude/prod-burnt @ 9063fb34; Linux, 3 other jobs beside
- data_tools: **FAIL, 70 of 76 gates pass**, 643 s

| red gate | what | the lane's own? |
|---|---|---|
| fork_drift doc check | docs/FORK_DRIFT.md is stale: 1862 -> 1872 files, 36 -> 35 identical, 178 -> 179 and 170 -> 171 with versions. Regenerate with tools/fork_drift | yes |
| audio_bus_lint tests, check | `game/audio/tests/test_audio_buses.gd:82 set_bus_send takes no audio lock` (the test's own line) | no: trial-s4b 1625c8ad too |
| raw_rng_lint check, determinism_lint tests | `game/rig/figure/tools/bench_crowd.gd`: 1 global RNG use | no: trial/s4b too |
| world_grammar tests | the golden plan is stale | no: trial-stage3 4822f529 too |

op_lint and save_audit are green here. The lead's note of 13:15 ET says that the bus lint and raw_rng are cured on claude/trial-s4b 12539b2e.
