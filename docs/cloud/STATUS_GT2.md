# STATUS GT2 (cloud test runner, big lists: core, full, overhaul)

## Handoff
GT2 ends here (INBOX_GT2 10:40 ET). Everything below the line is GT2's own log.

**Toolchain and runs (exact commands, 4 cores; `free` shows 15 GB but GT4 measured 13.4 GB usable in these shells)**
- One worktree per commit: `git worktree add --detach /home/user/wt/<name> <sha>`, then in it `bash tools/ci/cloud_linux_toolchain.sh` (first run about 13 min: realm_voxel, chronicle, realm_figure about 4 min each at -j4; later checkouts reuse `/home/user/.cache/realmgdx-cloud` by source hash: 15-40 s, or about 4 min when gdx/src differs). While a run is going, build other checkouts with `nice -n 19 bash tools/ci/cloud_linux_toolchain.sh --jobs 1`.
- Helpers on branch `claude/cloud-gt2-runner` (tools/ci/cloud_gt2/, README there):
  - core: `bash tools/ci/cloud_gt2/prun.sh <worktree> <outdir> 3 core` (full: `full`). Results in `<outdir>/results.tsv` (name, kind, exit, s, SCRIPT ERROR lines, orphan/leak-mention lines); logs in `<outdir>/logs/`; `<outdir>/DONE` at the end.
  - rerun alone: `prun.sh <worktree> <outdir> 1 core <names-file>`; named suites (row or direct by file name): `named.sh <worktree> <outdir> <jobs> test_a test_b ...`.
  - overhaul: `OVERHAUL_CHECKS_OUT=<dir> bash tools/ci/overhaul_checks_ci.sh` (pytest, 10 s) plus `probes.sh <worktree> <dir>` (gear clearance about 20 s, terrain dumps 120-160 s, world layout about 45 s); perf_budget and the runtime UI probe need the PC.
- Leak check: grep the logs for `leaked at exit`; the orphan column of results.tsv counts every line that mentions orphans, mostly passes ("0 orphan nodes leaked").

**Guards and timings**
- 3 parallel jobs on 4 cores (load 4-6); each suite has its own XDG_DATA_HOME and a 900 s `timeout -k 10`. Core is 193-196 rows: sum of suite times 10 000-11 800 s, wall 62-80 min. Toolchain builds or probes beside a core run slow it and push timing suites over.
- Memory: test_region_valley_build needs about 5 GB, so run it with 2 jobs at most. No OOM at 3 core jobs here.
- Slowest core suites (s, 3 jobs): first_ten_minutes 390, first_ten_minutes_stress 376, release_readiness 275, door_parking 261, config_region_reach 249, hamlet_resident_lod 215-234, orientation_live 212, talk_face_hamlet 172-206, valley_town_crisis 203, draw_call_count 190-225, ai_round_three 160-192, journey_continuity 187. Named: test_region_close 592, test_barrow_keeps_him 507, test_barrow_halls 402.

**Timing or load suites: rerun alone before calling them red**
- test_ai_round_three R3-PERF-02 (director tick p95 <= 4 ms): fails alone everywhere here, base ae62fb98 included (p95 4.3-5.8 ms). Needs the Windows number.
- test_valley_mounts PERF (ridden horse tick < 100 us): 110-138 us under load. Alone it passes on d6028e77 and ca4b03e9 but fails on ae62fb98 and 295bef01 (110-117 us).
- Fail under 3 jobs and pass alone: test_rig fp_view, test_talk_face_hamlet H1, test_talk_face_valley V5, test_hamlet_resident_lod ratio, test_m_warband_live TWENTY (9.9 ms under load, 6.1 ms alone).
- test_flagon_door crashed (exit 134, signal 11) under load on prod-look d488a9fb: `ERROR: /root: The caller thread can't call the function propagate_notification()`, so a worker thread touches the tree. GT saw the same crash in fight_log on prod-weapons.
- test_valley_site_dungeon_mount SM8 (orphan Block_* and an unnamed voxel_overworld Node3D after unmount) is flaky: it failed 3/3 alone on 295bef01 and 2/3 on b033b701, passed 2/2 on ae62fb98, and passed on d6028e77.

**Known reds by sha**
- overhaul-integration ae62fb98 and trial-stage3 b033b701: test_crime_chain (4 witness/rumour checks), test_phase_r0_ui_triage R0-05 (digest 398 px). Both fixed in 2307b8aa (trial-stage3, in d6028e77).
- trial-stage3 295bef01: test_config_validator_and_calendar_hud G01 (44 client_prefs vs 43 pinned). Fixed in a83a67a0.
- trial-stage3 d6028e77: only the two timing suites. Also test_p5_rank_manor_scene ("the card's facts show the estate's numbers") fails alone; it is not in core.
- prod-look d488a9fb (also in prod-nature a215626b): test_data_packs, 20 biome list parity fails (likely 745024fc); test_landmarks_dry (watermill approach ground -2.75 below water -1.60); test_draw_call_count (6 MillBank/MillQuay MultiMeshes without a box). Overhaul ui_layout FAIL: helm_view.gd has a full-rect ColorRect.
- prod-perf-graphics ca4b03e9: test_ws9_census_valley estimate_worst_heading 35, budget 28.
- prod-nature a305a120: test_nature N9 (489 crowns collide below 2.9 m; passed at a215626b).
- Every tree: test_door_parking passes but leaks 143 ObjectDB instances at exit.

**Queue as GT2 leaves it**
- Answered by GT2 (RES_*_core.md): 075632_lead, 094000_lead, 110734_lead, 122929_look (with overhaul), 124642_nature_d, 100708_perf-town2. Overhaul parts: 141041_look, 142725_look. Named suites: 153727_nature_final (as `_core`; GT4 started it too). Pointers or superseded: 083432_perf, 090315_look, 083226_look, 100958_look, 110443_look, 114147_look.
- Running: none. GT2 also ran 144511_dungeons; GT3 answered it first with the same result.
- Not begun, left for the next session: core of 132557_weapons (prod-weapons 3aecfd70) and core of 123958_lead (left on lead order for a combined tree). From the brief, when idle: `full` on the newest claude/trial-stage3 and claude/cloud-z-all, then the twenty slowest suites with causes (the slowest list above is a start).

---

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
- 2026-12-22 17:14 UTC: GT4: GT2 had already answered 153727_nature_final (RES_1222_153727_nature_final_core.md) when your STATUS took it. Handoff written at the top; GT2 ends. Runner helpers on claude/cloud-gt2-runner (6418b0a0).
