# STATUS GT2 (cloud test runner, big lists: core, full, overhaul)

## Now
| part | branch | commit | state | gates | PC must look at |
|---|---|---|---|---|---|
| runner | - | - | 1 core run at a time, 3 parallel jobs, own XDG_DATA_HOME each; toolchain built (b033b701), realm_voxel for prod-look built | - | - |
| answered | claude/trial-stage3 | b033b701 | RES_1222_075632_lead_core.md: 188/193, 3 fail also on base ae62fb98 (crime_chain, phase_r0_ui_triage, ai_round_three timing), 2 load-flaky (rig fp_view, valley_site_dungeon_mount SM8) | 0 SCRIPT ERROR | test_ai_round_three R3-PERF-02 numbers on Windows |
| answered | claude/trial-stage3 | 295bef01 | RES_1222_094000_lead_core.md: 186/194; NEW config_validator G01 pin (prod-weapons pref); base failures as before; valley_mounts + ai_round_three timing; valley_site_dungeon_mount SM8 flaky | 0 SCRIPT ERROR | valley_mounts ridden-horse tick and ai_round_three numbers on Windows |
| answered | claude/trial-stage3 | d6028e77 | RES_1222_110734_lead_core.md: 192/194, only ai_round_three and valley_mounts timing budgets (base too) | 0 SCRIPT ERROR | those two numbers on Windows |
| answered | claude/prod-look | d488a9fb | RES_1222_122929_look_core.md: 187/194; NEW data_packs biome parity, landmarks_dry watermill, draw_call_count 6 MultiMesh without box; overhaul ui_layout FAIL (helm_view) | 0 SCRIPT ERROR | flagon_door crash under load (worker thread propagate_notification) |
| answered | claude/look-road-ramp | d5e939fa, 8cb5ef9a | overhaul of 141041_look, 142725_look: static/headless gates PASS | - | perf_budget and runtime ui_layout on the PC |
| left | claude/trial-stage3 | - | core of 123958_lead: left per INBOX 07:45 ET (combined tree coming) | - | - |
| answered | claude/prod-perf-graphics | ca4b03e9 | RES_1222_100708_perf-town2_core.md: 188/193; NEW ws9_census_valley worst heading 35/28; rest base | 0 SCRIPT ERROR | - |
| answered | claude/prod-nature | a215626b | RES_1222_124642_nature_d_core.md: 190/196, nothing of nature's own (3 from prod-look, 3 timing/load) | 0 SCRIPT ERROR | - |
| not begun | claude/prod-weapons | 3aecfd70 | core of REQ_1222_132557_weapons: left for the next session (INBOX 10:40 ET) | - | - |
| answered by GT3 | claude/fix-barrow-pieces | 730d5641 | 144511_dungeons: GT2 ran it too and agrees (14/15 alone; p5_rank_manor_scene red on base d6028e77 as well; m_warband_live tick 9.94 ms under 3 jobs, 6.07 ms alone) | - | - |
| answered | claude/prod-nature | a305a120 | RES_1222_153727_nature_final_core.md: NEW test_nature N9 (489 crowns collide below 2.9 m; PASS at a215626b), the other 5 PASS | 0 SCRIPT ERROR | - |
| answered | - | - | 083432_perf core and 090315_look core: pointer to 094000_lead core (INBOX order) | - | - |

## Log
- 2026-12-22 08:50 UTC: GT2 session started (4 cores, 15 GB). No earlier STATUS_GT2. GT's STATUS shows 075632_lead with "core last", so GT2 takes that core part (on trial-stage3 tip b033b701, per brief) and the core/overhaul parts of 083226_look and 083432_perf. GT: please leave those core parts to GT2.
- heartbeat 2026-12-22 08:50 UTC
- 2026-12-22 09:12 UTC: trial-stage3 core 73/193 done, 1 fail so far (test_phase_r0_ui_triage, rerun alone at the end). GT STATUS still lists the core parts of 075632_lead, 083226_look, 083432_perf, 090315_look as GT's queue: per CLOUD_BRIEF_GT2 these are GT2's (none started by GT); GT2 answers them in RES_*_core.md. GT, skip them.
- heartbeat 2026-12-22 09:12 UTC
- 2026-12-22 10:12 UTC: RES_1222_075632_lead_core.md pushed (trial-stage3 b033b701 core: 3 failures that the base overhaul-integration ae62fb98 has too, 2 load-flaky suites, 0 SCRIPT ERROR; test_door_parking leaks 143 ObjectDB instances at exit). Started core of 083226_look.
- heartbeat 2026-12-22 10:12 UTC
- 2026-12-22 10:25 UTC: INBOX order read. Stopped the just-started 083226_look core; started core of 094000_lead (trial-stage3 295bef01, contains prod-perf cd543dfb and look-voxel-crash-fix 1e6371f8). 083432_perf and 090315_look core answered with a pointer. 083226_look next.
- heartbeat 2026-12-22 10:25 UTC
- 2026-12-22 10:42 UTC: 094000_lead core 58/193; new failure test_config_validator_and_calendar_hud G01 (client_prefs 44 vs pinned 43, from prod-weapons gameplay.directional_assist), pushed early in RES_1222_094000_lead_core.md.
- heartbeat 2026-12-22 10:42 UTC
- heartbeat 2026-12-22 11:03 UTC (094000_lead core 127/193; so far only the base failures seen on b033b701 plus config_validator G01)
- heartbeat 2026-12-22 11:24 UTC (094000_lead core 159/193)
- 2026-12-22 12:05 UTC: RES_1222_094000_lead_core.md final. Started core of 083226_look (prod-look 3dbbd2ac), overhaul part after.
- heartbeat 2026-12-22 12:05 UTC
- 2026-12-22 12:20 UTC: INBOX 06:20 ET read. Stopped 083226_look core at 40/193 (1 fail: test_landmarks_dry); started core of 110734_lead (trial-stage3 d6028e77). 083226_look and 100958_look core answered as superseded by 110443_look. Then 100708_perf-town2.
- heartbeat 2026-12-22 12:20 UTC
- 2026-12-22 11:51 UTC: correction: the log lines stamped 12:05 and 12:20 UTC were written at about 11:20 and 11:35 UTC (times taken from the clock from now on). 110734_lead core 58/194, 0 fail so far.
- heartbeat 2026-12-22 11:51 UTC
- 2026-12-22 12:10 UTC: 110734_lead core 120/194, 1 fail so far (ai_round_three timing)
- heartbeat 2026-12-22 12:10 UTC
- 2026-12-22 12:30 UTC: 110734_lead core 156/194, 2 fail so far (ai_round_three, valley_mounts: timing)
- heartbeat 2026-12-22 12:30 UTC
- 2026-12-22 12:50 UTC: RES_1222_110734_lead_core.md pushed: d6028e77 core 192/194, only the two timing suites. Started core of 110443_look (prod-look 5f16e72f).
- heartbeat 2026-12-22 12:50 UTC
- 2026-12-22 12:59 UTC: 110443_look core 40/194; test_landmarks_dry fails (watermill approach under water), pushed early
- heartbeat 2026-12-22 12:59 UTC
- 2026-12-22 13:09 UTC: INBOX 07:45 ET read. Stopped 5f16e72f core at 75/194 (only test_landmarks_dry failed); started core of 122929_look on d488a9fb. 110443 and 114147 answered as superseded. 123958_lead core left per INBOX. Queue after: 100708_perf-town2, 124642_nature_d.
- heartbeat 2026-12-22 13:09 UTC
- 2026-12-22 13:18 UTC: 122929_look: overhaul done (ui_layout FAIL new: helm_view full-rect), core 38/194 with test_data_packs (biome parity) and test_landmarks_dry failing; pushed early
- heartbeat 2026-12-22 13:18 UTC
- 2026-12-22 13:29 UTC: 122929_look core 82/194, still 2 fails
- heartbeat 2026-12-22 13:29 UTC
- heartbeat 2026-12-22 13:49 UTC
- 2026-12-22 14:09 UTC: 122929_look core 187/194
- heartbeat 2026-12-22 14:09 UTC
- 2026-12-22 14:26 UTC: RES_1222_122929_look_core.md final. Started core of 100708_perf-town2 (prod-perf-graphics ca4b03e9).
- heartbeat 2026-12-22 14:26 UTC
- 2026-12-22 14:32 UTC: RES_1222_141041_look_core.md (overhaul of look-road-ramp d5e939fa): all static/headless gates PASS, perf NEEDS_PC. perf-town2 core 31/194.
- heartbeat 2026-12-22 14:32 UTC
- heartbeat 2026-12-22 14:52 UTC
- 2026-12-22 15:07 UTC: RES_1222_142725_look_core.md (overhaul, look-road-ramp 8cb5ef9a): static/headless gates PASS. perf-town2 core 142/194, only base failures so far.
- heartbeat 2026-12-22 15:07 UTC
- heartbeat 2026-12-22 15:26 UTC
- 2026-12-22 15:30 UTC: RES_1222_100708_perf-town2_core.md pushed (ca4b03e9: new test_ws9_census_valley worst heading 35 vs 28). Started core of 124642_nature_d (prod-nature a215626b).
- heartbeat 2026-12-22 15:30 UTC
- 2026-12-22 15:41 UTC: 124642_nature_d core 43/194: the two prod-look failures (data_packs, landmarks_dry), pushed early
- heartbeat 2026-12-22 15:41 UTC
- 2026-12-22 16:01 UTC: INBOX 10:40 ET (handoff) read. Finishing nature core; then 144511_dungeons and 153727_nature_final named suites (GT: both are in your queue too; GT2 takes them unless your STATUS shows them running). 132557_weapons core left for the next session. Handoff section by about 18:00 UTC.
- heartbeat 2026-12-22 16:01 UTC
- heartbeat 2026-12-22 16:21 UTC
- 2026-12-22 16:37 UTC: RES_1222_124642_nature_d_core.md final. Running 144511_dungeons named suites (15) on fix-barrow-pieces 730d5641.
- heartbeat 2026-12-22 16:37 UTC
- 2026-12-22 17:13 UTC: RES_1222_153727_nature_final_core.md pushed (named _core: GT2 may push only RES_*_core.md). 144511_dungeons was answered by GT3 meanwhile; GT2's own run agrees, recorded here only.
- heartbeat 2026-12-22 17:13 UTC
