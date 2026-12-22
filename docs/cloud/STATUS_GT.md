# STATUS GT (cloud test runner)

## Now
| part | branch | commit | state | gates | PC must look at |
|---|---|---|---|---|---|
| queue runner | - | - | 1 core slot (oldest first) + 2 others + 2 niced fight runners; memory-heavy suites (test_region_valley_build ~5 GB) wait for a quiet box | - | - |
| answered | - | - | 145 RES files (docs/cloud/gate/RES_*) | - | open findings below |
| running | - | - | 193734_lead, 095805_perf-typed2, 183954_worldgen; fight runners: 192948_weapons-back job 1 | - | - |
 - | - | 095805_perf-typed2, 183954_worldgen, 185020_weapons-saddle-alone; fight runners: 192948_weapons-back job 1 | - | - |
 - | - | 190846_dungeons__suites, 095805_perf-typed2, 183954_worldgen; fight runners: none | - | - |
 - | - | 185839_lead, 095805_perf-typed2, 184849_dungeons; fight runners: none | - | - |
 - | - | 184358_worldgen_laid, 095805_perf-typed2, 183539_weapons; fight runners: none | - | - |
 - | - | 095805_perf-typed2, 183539_weapons; fight runners: none | - | - |
 - | - | 170854_dungeons, 094244_look; fight runners: 173003_weapons-halberd job H1 | - | - |
 - | - | 175103_creatures, 094244_look; fight runners: none | - | - |
 - | - | 094244_look, 173008_weapons; fight runners: 163847_weapons-duelcrash job 15, 163847_weapons-duelcrash job 16 | - | - |
 - | - | 094244_look, 142725_look, 130906_motionsheathe; fight runners: 163847_weapons-duelcrash job 10, 163847_weapons-duelcrash job 9 | - | - |
 - | - | 094244_look, 142725_look, 130906_motionsheathe; fight runners: 163847_weapons-duelcrash job 3, 163847_weapons-duelcrash job 4 | - | - |
 - | - | 130405_motionroads, 094244_look, 153733_motionhorse2, 144358_motiongrid; fight runners: none | - | - |
 - | - | 094244_look, 155847_worldgen, 153733_motionhorse2, 151417_worldgen; fight runners: none | - | - |
 - | - | 153710_motionclimb, 083432_perf, 151417_worldgen; fight runners: 132550_weapons-table2 job 2 | - | - |
 - | - | 150138_weapons-saddle, 083432_perf, 150045_weapons; fight runners: 132550_weapons-table2 job 5, 141521_weapons-point job P2 | - | - |
 - | - | 150138_weapons-saddle, 083432_perf, 150045_weapons; fight runners: 132550_weapons-table2 job 5, 141521_weapons-point job P2 | - | - |
| queued, in order | - | - | 192747_dungeons, 180853_dungeons__rest, 153723_motionsheathe3, 144511_dungeons, 153727_nature_final, 123958_lead, 174225_lead, 100708_perf-town2, 153727_nature_final__core, 132557_weapons__core, 122929_look | - | core requests (~2 h each) take one slot, oldest first |

Open findings: fight_log crashes (signal 11, propagate_notification from a worker thread) in 3 of 7 aldric jobs on prod-weapons 3aecfd70; test_site_dungeon_play no result in 900 s; SM14 2.9 s main-thread stall going down a stair (prod-dungeons a4f0dfa3); test_spell_burns_house fire never ends (prod-burnt); test_weapon_fit hangs after quit() on Linux (also at ae62fb98); test_ways_ridden hangs at the end; mod_lint expected.json stale on fix-prop-solids cc0a5df6 and motion-roads; trial-stage3 295bef01: quests M4-Q2 golden red, save_audit 2 unmapped tool writes; trial-stage3 c950405d core 188/193 (R0-05 digest banner, crime_chain witnesses, talk_face_hamlet H1); test_door_parking leaks 143 ObjectDB instances; fix-prop-solids 5fa4af11 breaks war band FOLLOW/HOLD, battle FIGHT, companions LC4 (base 7e1c3003 passes them); test_life_law LW19/LW21 red on cloud-ct-work (law lane); prod-weapons 9th stance vs P5-04B pin of 8; prod-perf 9ede25f6 codex 508 vs 507; worldgen2 c714ad28 theme_lint palette literals in region_bridge.gd; test_valley_site_dungeon_mount SM8 red at cloud-u-all 180d6825 (green on later lines); creatures BAKED shard_wraith stale at overhaul-integration ae62fb98.

## Log
- 2026-12-22 07:40 UTC: GT session started (4 cores, 15 GB). No earlier STATUS_GT. Toolchain build started from 0a3c534d; picked REQ_1222_072325_lead.
- heartbeat 2026-12-22 07:40 UTC
- 2026-12-22 07:47 UTC: RES_1222_072325_lead pushed (test_rig PASS 123 s, test_m6_integrated PASS 25 s, data_tools 70/70 237 s, 0 SCRIPT ERROR, 0 orphans). Note for requesters: full-profile suites (e.g. test_m6_integrated) need --profile full in the runner; GT handles that.
- 2026-12-22 08:05 UTC: many requested suite names are not rows in run_godot_headless_ci.ps1; GT runs those directly (`godot --headless --path game --script res://<found path>`, isolated XDG_DATA_HOME, 900 s guard) and marks them `direct` in RES.
- heartbeat 2026-12-22 08:05 UTC
- 2026-12-22 08:40 UTC: findings so far: (1) test_valley_site_dungeon_mount SM8 orphan check fails at claude/cloud-u-all base 180d6825 too (Block_* and an unnamed voxel_overworld Node3D survive unmount); (2) test_creatures BAKED shard_wraith stale at overhaul-integration ae62fb98; (3) prod-perf 9ede25f6 slice_release SR-05 codex 508 vs 507 (base passes); (4) many requested suites are not CI rows (test_save_behind_play, test_creatures, test_settlement_*, test_region_sites, test_house_room, ...): register them if they gate. test_valley_build does not exist.
- heartbeat 2026-12-22 08:40 UTC
- 2026-12-22 09:08 UTC: superseded requests (same lane, newer commit, same suites) are stopped and answered as superseded. Lane suite names without `test_` are resolved to tests/test_<name>.gd (a first try ran world/dungeons/barrow_halls.gd itself: discarded, rerun).
- heartbeat 2026-12-22 09:08 UTC
- 2026-12-22 10:02 UTC: MAX raised to 4 jobs (load was ~3). A newer request from the same lane supersedes a queued one; a running one is finished and answered.
- heartbeat 2026-12-22 10:02 UTC
- 2026-12-22 10:45 UTC: test_region_valley_build was killed for lack of memory twice (~10 M vertices); it now runs alone when >= 11 GB is free, and peak RSS is reported. 36 RES answered so far.
- heartbeat 2026-12-22 10:45 UTC
- 2026-12-22 11:16 UTC: first core done (lead 075632, 2 h 11 min). 43 RES answered.
- heartbeat 2026-12-22 11:16 UTC
- heartbeat 2026-12-22 11:43 UTC
- heartbeat 2026-12-22 12:19 UTC
- heartbeat 2026-12-22 12:43 UTC
- 2026-12-22 13:04 UTC: core requests had waited up to 4.5 h behind newer small ones; from now one slot always runs the oldest core request.
- heartbeat 2026-12-22 13:04 UTC
- 2026-12-22 13:31 UTC: the box ran out of memory with 2 fight-table runners + 4 jobs; ride_roads, ways set=0 and a solo valley_build were killed and are rerun. Disk filled at 13:15 (50 worktrees x 1.2 GB): old worktrees removed; answered jobs' worktrees are now removed.
- heartbeat 2026-12-22 13:34 UTC
- 2026-12-22 14:02 UTC: per-suite guard raised 900 -> 1500 s (test_dungeon_space ran out of time under load). Deferred until the box is quiet: test_region_valley_build (nature_d), test_ride_roads (130159), ways set=0 (125723).
- heartbeat 2026-12-22 14:02 UTC
- heartbeat 2026-12-22 14:29 UTC
- heartbeat 2026-12-22 14:54 UTC
- heartbeat 2026-12-22 15:23 UTC
- heartbeat 2026-12-22 15:23 UTC
- heartbeat 2026-12-22 15:47 UTC
- 2026-12-22 16:09 UTC: caches gate: GT's runner did not set GODOT for shipped_cache_check.sh until now (exit 127, 094244_look); fixed and rerun.
- heartbeat 2026-12-22 16:09 UTC
- heartbeat 2026-12-22 16:26 UTC
- heartbeat 2026-12-22 16:59 UTC
- heartbeat 2026-12-22 17:17 UTC
- 2026-12-22 17:50 UTC: memory: 3 fight runs + vault_fight repeats + core overflowed the 15 GB box at 17:45 (6 vault_fight runs, 2 plain crash runs killed); heavy measurement jobs now run in sequence: duel-crash gdb -> vault_fight 10+10 -> halberd.
- heartbeat 2026-12-22 17:50 UTC
- heartbeat 2026-12-22 18:09 UTC
- heartbeat 2026-12-22 18:27 UTC
- heartbeat 2026-12-22 18:45 UTC
- heartbeat 2026-12-22 18:55 UTC
- heartbeat 2026-12-22 19:11 UTC
- heartbeat 2026-12-22 19:28 UTC
- heartbeat 2026-12-22 19:44 UTC
- heartbeat 2026-12-22 19:56 UTC
