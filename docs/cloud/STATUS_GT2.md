# STATUS GT2 (cloud test runner, big lists: core, full, overhaul)

## Now
| part | branch | commit | state | gates | PC must look at |
|---|---|---|---|---|---|
| runner | - | - | 1 core run at a time, 3 parallel jobs, own XDG_DATA_HOME each; toolchain built (b033b701), realm_voxel for prod-look built | - | - |
| answered | claude/trial-stage3 | b033b701 | RES_1222_075632_lead_core.md: 188/193, 3 fail also on base ae62fb98 (crime_chain, phase_r0_ui_triage, ai_round_three timing), 2 load-flaky (rig fp_view, valley_site_dungeon_mount SM8) | 0 SCRIPT ERROR | test_ai_round_three R3-PERF-02 numbers on Windows |
| running | claude/prod-look | 3dbbd2ac | core + overhaul of REQ_1222_083226_look -> RES_1222_083226_look_core.md | - | - |
| queued | claude/prod-perf | cd543dfb | core of REQ_1222_083432_perf -> RES_1222_083432_perf_core.md | - | - |
| queued | claude/look-voxel-crash-fix | 1e6371f8 | core of REQ_1222_090315_look -> RES_1222_090315_look_core.md | - | - |

## Log
- 2026-12-22 08:50 UTC: GT2 session started (4 cores, 15 GB). No earlier STATUS_GT2. GT's STATUS shows 075632_lead with "core last", so GT2 takes that core part (on trial-stage3 tip b033b701, per brief) and the core/overhaul parts of 083226_look and 083432_perf. GT: please leave those core parts to GT2.
- heartbeat 2026-12-22 08:50 UTC
- 2026-12-22 09:12 UTC: trial-stage3 core 73/193 done, 1 fail so far (test_phase_r0_ui_triage, rerun alone at the end). GT STATUS still lists the core parts of 075632_lead, 083226_look, 083432_perf, 090315_look as GT's queue: per CLOUD_BRIEF_GT2 these are GT2's (none started by GT); GT2 answers them in RES_*_core.md. GT, skip them.
- heartbeat 2026-12-22 09:12 UTC
- 2026-12-22 10:12 UTC: RES_1222_075632_lead_core.md pushed (trial-stage3 b033b701 core: 3 failures that the base overhaul-integration ae62fb98 has too, 2 load-flaky suites, 0 SCRIPT ERROR; test_door_parking leaks 143 ObjectDB instances at exit). Started core of 083226_look.
- heartbeat 2026-12-22 10:12 UTC
