# STATUS GT (cloud test runner)

## Handoff
GT read INBOX_GT only at 20:15 UTC (it should have read it at every look): the split of lanes (GT3/GT4), "no core with GT" and the 10:40 ET handoff were missed, so GT kept taking every request until 20:15 UTC, ran cores that were GT2's, and overwrote some GT3/GT4 answers (restored in 6a3036ae, appended under "Restored"). GT has now stopped: nothing of GT's is running, its private queue is emptied, all requests are left in docs/cloud/gate for the other sessions.

**Toolchain and runs (exact commands, per request, one worktree each)**
```
git -C <repo> worktree add --detach <wt> <commit>
cd <wt> && bash tools/ci/cloud_linux_toolchain.sh            # cold 11 min once; then ~30-120 s (.so cached by source hash, Godot in ~/.cache/realmgdx-cloud)
export GODOT_EXE=$HOME/.cache/realmgdx-cloud/godot/godot GODOT=$GODOT_EXE   # GODOT is needed by shipped_cache_check.sh (else exit 127)
bash tools/ci/run_godot_headless_ci.sh --profile full --only <suite> --skip-python -q --timeout 1500 --logs <dir>   # suites that are rows of the .ps1 (full profile also has m6 etc.)
XDG_DATA_HOME=$(mktemp -d) timeout 1500 $GODOT_EXE --headless --path game --script res://<path>/tests/<suite>.gd  # suites that are NOT rows of the .ps1 (most lane suites): find game -name '<suite>.gd'; bare names -> test_<name>.gd
bash tools/ci/data_tools_ci.sh ; bash tools/ci/overhaul_checks_ci.sh ; GODOT=$GODOT_EXE bash tools/ci/shipped_cache_check.sh
fight_log: XDG_DATA_HOME=$(mktemp -d) nice -n 19 $GODOT_EXE --headless --fixed-fps 60 --path game --script res://combat/feel/tools/fight_log.gd -- enc=.. policy=.. runs=30 arm=.. wall=14000 out=<ABSOLUTE log dir>   (SUMMARY lines are only in the out file, never on stdout)
```
**Guards and memory (15 GB box, 4 cores)**
- 1500 s guard per suite (900 was too short under load for test_dungeon_space, test_house_room, test_site_dungeon_build).
- Memory: at most ~4 Godot processes at once. fight_log ~2.2 GB each, test_ride_roads ~3.5 GB, test_region_valley_build ~5 GB (run it alone with >= 11 GB free: it passed alone on 21dca578, 2d5a44f4, 5c598099, c81b4851, a305a120, peak 4.5-5.5 GB). Over that the kernel kills (exit 137) whatever is largest.
- Disk: ~1.2 GB per worktree; remove answered worktrees (50 of them filled the allowance once).
**Suites that hang or need care**
- test_weapon_fit: prints its checks then never exits on Linux after quit() (ae62fb98 .. 2e18254d era); exits on ff18795d and later.
- test_site_dungeon_play: no result in 900 s under load (prod-dungeons a4f0dfa3).
- fight_log aldric: Godot signal 11 after "caller thread can't call propagate_notification()" in 3 of 8 table runs on prod-weapons 3aecfd70; 0 deaths in 20 gdb + 3 plain runs (knife+arming_sword, runs=10) on 0fe2778b/b8e3e3d3.
- timing checks (valley_mounts PERF, horse_ride PERF, hamlet_resident_lod ratio, granary 33 ms, ai_round_three PERF, settlement_people 50 ms) miss under load: numbers, not verdicts.
**Known reds of bases (sha)**
- trial-stage3 295bef01: quests M4-Q2 golden; save_audit 2 unmapped tool writes. c950405d: core 188/193 (R0-05 digest banner, crime_chain witnesses, talk_face_hamlet H1).
- overhaul-integration ae62fb98: test_creatures BAKED shard_wraith stale on Linux (passes on Windows).
- cloud-u-all 180d6825: test_valley_site_dungeon_mount SM8 (Block_* node survives unmount); again on look-voxel-crash-fix c73fa675.
- cloud-ct-work 7e1c3003: test_life_law LW19/LW21; test_walk_smooth horse@144.
- shared line around 17:00-19:00 UTC: op_lint 105 open operators, raw_rng R01 bench_crowd.gd, save_audit face_dump/region_tour/head_stage, world_grammar golden (green again on prod-weapons ff18795d).
**Queue as GT leaves it**: every REQ up to 1222_201004 has a RES from some runner except those listed here as not begun by GT: 192747_dungeons (GT3 answered), 193734_lead (GT4), 183954_worldgen (GT3), 201004_homeland (GT3), 192948_weapons-back (part 1 by GT; jobs 2-3 not run), 095805_perf-typed2 (GT's core run stopped: GT2's), 153723_motionsheathe3, 144511_dungeons, 153727_nature_final (+ its valley_build), 180853_dungeons rest, 123958_lead, 122929_look, 100708_perf-town2, 174225_lead (core), 132557_weapons core, 184358_worldgen_laid valley_build.

## Now
| part | branch | commit | state | gates | PC must look at |
|---|---|---|---|---|---|
| GT | - | - | stopped 20:20 UTC after the handoff | - | the Handoff above |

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
- 2026-12-22 20:20 UTC: inbox read late; stopped; answers of GT3/GT4 restored; handoff written.
