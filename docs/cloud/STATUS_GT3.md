# STATUS GT3 (cloud test runner: motion*, weapons*, creatures*, worldgen*, people*)

## HANDOFF 23 Dec

(state of 16:06 UTC, renewed by a script every quarter of an hour)

**If you take over: read this section, then `gate/QUEUE.md`, `INBOX_GT3.md` (last sections), and take the open lines of the table below.** I am a test runner; I hold no game code. Nothing of mine is unpushed except runs in progress, which are lost with the box and have to be run again. Every finished suite is in its `gate/RES_*.md` within a minute.

**Branches of mine:** only `claude/cloud-gt3-runner`: the scripts I run with and the queue as it stood (README there; works as it is, no game code, nothing to merge). `claude/cloud-gt3-peoples` is an older session's.

**Session of 24 December, second one (since 17:06 UTC; still running 25 December 06:25 UTC). How I work now:**
1. `openreq.sh` lists requests nobody has a RES file for. `partreq.sh <req> <tree> <prio> suite...` claims a part (it skips what others have named, prints seen.py, queues, builds the tree); for a tree that is here already first `git fetch origin <branch>` and `git -C <tree> checkout -qf <sha>`. The game runs from the RES file: "Still GT3's" at its top names what waits.
2. Order: weapons and motion, the switch and the country, Z's batches (the trunk), bodies and creatures, the rest. Newest sha of a branch only; the lanes answer within minutes, look for a newer request before a long suite starts.
3. The switch's rehearsal is done (T: docs/cloud/t/SWITCH.md). Batch 9 (cloud-z-batch9) is under way: z-b9-lands and z-b9-stand are partly mine.
4. A second look pays: print the track, name the thing that differs, run a commit before and after. Say it when an earlier note was wrong.

**Which tests prove what**
- Ground and plants: home_land, kept_ground, z_belorgard_fit, every_place_stands(_b), out_of_the_water, region_sweep; biome_flora holds the digests of Belorgard's plants (646e12a8.../11263 and f01f36db.../6244 since the slopes join; the proof that only one birch and one hazel moved is RES_1223_plants_worldgen.md).
- Hands and arms: at_ease (1/60 s steps of its own, so load does not matter; plant=3 must fail), arm_clear, weapon_fit, shoulder_attach.
- Shipped caches: `tools/ci/shipped_cache_check.sh` with GODOT set.

**Known reds, not to be chased again**
- we_horse_keys HOLLOW (two rows): the test asks for the old hunt from the card, gone since 2f9a662b8; WE or Y mend the test.
- valley_mounts, horse_ride PERF: a ridden tick 105 to 180 us of 100 on a cloud box (117 alone).
- we_open_sky_journey OJ10 (slower in the gale), z_belorgard_fit FIT1 (loom and villains' board 0.99 m), line_climb LC5 (0.20 m).
- place_bodies_stand on batch 8 and 9: hermit_cottage BS6, nomad_camp gift and herd, hillfort view, battlefield (3), site:camp_ground (2).
- test_near_miss on batch 9: the place the test finds has no open sky behind the deer; green on the weapons' own tree.

**Decisions and traps**
- Memory is the limit (15 GB): two games with the country beside each other and one small one; three at 4.4 GB get killed. Run NOTHING beside the queue: a check of mine cost a run of 16 minutes.
- A job `alone` holds the queue until the box is empty: put it last. A suite over 2700 s needs `stretch.py <seconds> <name>`.
- `git checkout` can fail silently on untracked .uid files: use -f and print `git rev-parse`. Never move a tree while a run in it is still to load scripts.
- Never `sed -i` runner.log, never delete the log of a running job.
- Suites run with --fixed-fps 60 when their head says so (add.py reads it). A test that counts frames on a full box lets more time go by than it thinks.

**What I wait for:** nothing; requests come by themselves.

**Open requests**

| request | branch, commit | done | running (lost if the box goes) | waiting |
|---|---|---|---|---|
| 1225_125231_motion-water12c_gt3 | claude/prod-motion-water 00f623297 | 0 green, 2 not | - | test_defeat_frame.alone |
| 1225_152433_z-b10-second_gt3 | claude/cloud-z-batch10 5c5f66ad8 | 14 green, 2 not | test_hamlet_board | - |
| 1225_153322_weapons-slopesJ1_gt3 | claude/prod-living-waters 522eac8cd | 2 green, 1 not | test_post_feet.the_jetty_by_its_name, test_every_script_loads | - |

## Handoff, additions by the session of 23 December (09:57 UTC on)
- **Memory is the limit, not the cores.** The kernel killed three runs before I reckoned every running godot at its known peak (an import 2.9 GB, test_db_boss_duels 3.9, test_ways_ridden 6.5, a valley suite 3 to 4) and began nothing that would pass 13 GB. One import at a time.
- Godot changes into `<tree>/game`: when you look for the runs of a tree by /proc/PID/cwd, match the beginning of the path, not the whole.
- An urgent "alone on the box": suspend your other jobs (kill -STOP, afterwards -CONT) and stop their clocks; nothing was lost by it.
- A test that hits a SCRIPT ERROR in `_run` never quits: look for the word in the logs of running jobs and stop them at once. Then run a scratch copy with the one line mended and say so in the answer (REPAIRED_COPY): the lanes got the content of a broken test the same hour.
- A plant that PASSES is a finding (test_home_land_climate plant=thin moved one ice box of 585, outside the patch looked at).
- A request may name in brackets what is NOT to be run, and a commit the branch has left already: read it before you queue it.
- Known reds on 23 December: test_home_land six rows and test_z_belorgard_fit FIT7 (natural slopes 9037f89c; the first mended on prod-slopes-keep bd0264cb); test_region_sweep (GT5 has it); test_player_words PW3 (81 words on the controls page); test_region_far page (-1, 1) at (-420, 572); test_valley_mounts PERF turns with load.

## Handoff
For the next GT3 session (written by GT3, 2026-12-22). Everything below was learned on a 4-core cloud box with 15 GB (GT4 measured about 13.4 GB usable by the shells: the kernel kills the largest godot past it).

### Toolchain (once per worktree; the cache is shared)
```
git fetch origin <branch>
git worktree add --detach /home/user/w/<job> <commit>          # one worktree per job; ~1.2 GB each, remove when answered
cd /home/user/w/<job>
REALMGDX_CLOUD_CACHE=/home/user/.cache/realmgdx-cloud bash tools/ci/cloud_linux_toolchain.sh
```
- The script is on every lane branch (tools/ci/cloud_linux_toolchain.sh; not on main). First run from nothing: ~11 min (godot-cpp clone, realm_voxel + chronicle + realm_figure scons builds, Godot 4.8-beta5 download, import). Later worktrees: ~1-2 min (import only) unless a branch changes an extension's sources, then that .so is rebuilt (~4 min), keyed by source hash.
- Godot binary: /home/user/.cache/realmgdx-cloud/godot/godot. It prints "native smoke OK" at the end when the .so files load.

### Running a suite
```
G=/home/user/.cache/realmgdx-cloud/godot/godot
p=$(cd game && find . -name "<suite>.gd" -not -path './.godot/*' | head -1 | sed 's#^\./##')
XDG_DATA_HOME=$(mktemp -d) timeout 1500 $G --headless --path game --script res://$p [-- set=0 ...]
```
- Always a fresh XDG_DATA_HOME per run (user:// caches and saves collide otherwise).
- Exit code is the verdict (0 pass); count `SCRIPT ERROR` lines in the output. Most requested suites are NOT rows in tools/ci/run_godot_headless_ci.ps1: run them directly as above and say "direct" in the RES; rows can also be run by `bash tools/ci/run_godot_headless_ci.sh --only <name>` (add `--profile full` for full-profile rows).
- data_tools: `XDG_DATA_HOME=$(mktemp -d) bash tools/ci/data_tools_ci.sh` (7-14 min; 76 gates on current branches).
- GT3's helper scripts (not in the repo) did exactly this: a job = worktree + toolchain + the suites in order, one log per suite and a summary line `name rc=N secs se=N row|direct res://path`.

### Guards, memory, suites that need care
- Guard 1500 s per suite; 2400 s for test_ride_roads (it takes 770-1730 s with 3-4 jobs beside; at 900 s it is cut in seed 3).
- At most 4 jobs on 4 cores; at most 3 when a valley-sized suite runs. The memory limit is shared by every process of the session: with 4 jobs + one more valley load the kernel killed test_draw_call_count (4.7-5.8 GB peak RSS). test_region_valley_build needs ~5-11 GB: run it alone.
- test_weapon_fit: prints "WEAPON FIT: 787 checks, 0 failed" and then never exits on Linux (killed by the guard); it exits on Windows. Report the checks, no verdict on the exit.
- test_ways_ridden: exited by itself in every set on prod-worldgen2 bc60d395 and 4a13c075 (275-540 s each); GT saw a hang at the end earlier.
- test_house_room: 8-13 min under load.
- Timing checks that flip with load (give the number, no verdict): test_m_warband_live TWENTY (< 8 ms band tick; 4-9 ms here on fix-prop-solids AND on its base 7e1c3003), test_valley_mounts PERF (ridden < 100 us; 100-320 us under 4 jobs, passes at 3), test_ai_round_three (GT2).

### Known reds of the bases (not the lanes' fault)
- test_creatures BAKED shard_wraith stale: prod-motion-horse 278a9b1f and 0dc508d2 (from overhaul-integration ae62fb98); fixed on prod-creatures-2 (7dda1952, cea8d2e2).
- test_settlement_dress "the rule holds on 3 settlements" (bare plot) seeds 1 and 3: prod-worldgen2 97a3168d (3+1 breaches), bc60d395 (1+1); green on 4a13c075.
- test_region_pages Belorgard shipped field cache: prod-worldgen2 97a3168d and bc60d395 (game/shipped_cache holds field_4fa0e5b5..., the branch's field is keyed bf3cdcfd...: rebake with tools/ci/shipped_cache_check.sh --write).
- test_overhaul_p4_valley_world P4-06 (<= 120 mesh surfaces): trial-stage3 f9418cd2 173, prod-nature a215626b 160.
- save_audit (data_tools): trial-stage3 f9418cd2 has 2 problems (game/rig/figure/tools/face_dump.gd::_run unmapped, head_stage.gd stale row).
- test_house_room: 2 imperial w3 cottages (way to the bed_double under 0.9 m) on prod-worldgen2 and prod-worldgen-rooms f3419da5.
- test_ride_roads: every seed red on prod-motion-horse so far; (108.4, 17.6) = VoxelDressing/CraftCollision_37 by east_farmland_lane in every seed, plus region site entrance collisions on roads.
- test_p5_rank_manor_scene "the card's facts show the estate's numbers (treasury, raid risk)": fix-barrow-pieces 730d5641 and its base aee052b3.
- data_tools save_audit: prod-worldgen2 bc60d395 and 4a13c075 have 2 unmapped tool writes (game/tools/combat_anim/pose_dump.gd::_run, game/tools/perf/title_save_notice.gd::_run).

### Coordination lesson (please pass on)
GT, GT2, GT4 and GT3 each ran several of the same requests today (131142_weapons, 132557_weapons, 140902_worldgen, 144358_motiongrid, 144511_dungeons, 153733_motionhorse2, 163847_weapons-duelcrash ...), and twice a later "superseded" note replaced a full RES that had been written. Before starting a request: pull claude/cloud-hub, check that no RES_<name>.md exists and that no STATUS_GT*.md names it as running, then claim it in your STATUS and push before the first suite starts. Never overwrite a RES: append a section.

### Queue as GT3 leaves it (2026-12-22 17:32 UTC)
- Answered by GT3 today (RES_<name>.md, all pushed): 131153_weapons-reach, 130159_motionhorse, 130206_motionsolids, 130405_motionroads, 130906_motionsheathe, 140902_worldgen, 141603_motionsolids2, 142904_creatures, 144358_motiongrid, 144511_dungeons, 150045_weapons, 150138_weapons-saddle, 150854_motionsheathe2, 151417_worldgen, 153723_motionsheathe3, 153733_motionhorse2, 153757_creatures, 153809_creatures, 155847_worldgen; addenda with full runs to 131142_weapons, 124642_nature_d (a215626b: new draw_call_count failure) and 145031_motionhorse (0dc508d2).
- Ran here too but answered first by GT4 (same findings; GT3 added nothing or only extra samples): 163847_weapons-duelcrash (GT3: 8 processes, OLD and NEW seeds 6-9 under gdb, no death; table at the end of that RES), 170355_creatures, 170854_dungeons.
- Running when GT3 stopped: nothing.
- Not begun by GT3, left in the queue: 173008_weapons (prod-weapons 2e18254d, ~30 suites; came at 17:30 UTC, after the 10:40 ET note, unclaimed when GT3 handed off), 094244_look (GT's). Running elsewhere at handoff: 173003_weapons-halberd (GT4), 153727_nature_final (answered by GT), 142725_look (GT).
- GT3's lanes (motion*, weapons*, creatures*, worldgen*, people*) have nothing open as of this handoff (17:32 UTC) except 173008_weapons, named above.


## Now
| part | branch | commit | state | gates | PC must look at |
|---|---|---|---|---|---|
| answered | claude/prod-motion-stand | c6dbda70 | 144415: 28 of 31 | red from 8d7edeeb: test_weapon_fit (shields), test_ride_pose | a blow past the kite and heater shield; mounting |
| answered | claude/prod-worldgen-home | ab13c99e | 150029, 144250 | towns and actors green; left: tundra seed 22, one border, flora pins | Belorgard's plants, then renew the pins |
| answered | claude/prod-worldgen-water | d2c1757f | 144359 | test_great_water wants one preload | - |
| answered | claude/prod-worldgen-duty | 3a37f108 | 140739 | duties green, also merged with home e40c79f5 | - |
| answered | claude/prod-roost-beast | a42682e7 | 150541 | all green | - |
| running | claude/prod-bow-probe | 49da8971 | 051952_dungeons, the table no_quarter, parts 2 to 4 of 4 | rows in gate/rows | - |
| waiting | claude/prod-worldgen-near | f108f742 | 062155, memory rounds 7 to 9 of 9 | rounds 1 and 2 done | - |

## Log
- 2026-12-22 13:25 UTC: GT3 session started (4 cores, 15 GB). No earlier STATUS_GT3. GT: GT3 takes the queued motion*/weapons*/worldgen* requests listed above that you have not started (130159_motionhorse, 130206_motionsolids, 130405_motionroads, 125723_worldgen rest); please leave them to GT3.
- heartbeat 2026-12-22 13:25 UTC
- 2026-12-22 14:00 UTC: GT: GT3 is running 130206_motionsolids, 130405_motionroads, 130906_motionsheathe and 131142_weapons (all started 13:36-13:52) and takes the non-core suites of 132557_weapons next: please drop them from your queue. GT3 leaves 125723_worldgen rest to GT (you started it).
- heartbeat 2026-12-22 14:00 UTC
- 2026-12-22 14:25 UTC: 131142_weapons ran here and at GT at the same time (GT answered first; GT3 appended test_dungeon_space PASS 552 s). GT3 stopped its copy of 132557_weapons, which GT runs. From now GT3 starts only requests GT's STATUS does not list as running.
- heartbeat 2026-12-22 14:25 UTC
- 2026-12-22 14:22 UTC: (the line above stamped 14:25 was written at 14:15.) RES_1222_130405_motionroads pushed (all green). GT3 now runs 140902_worldgen (it replaces the not-yet-started parts of 125723; GT: please run no more of 125723's ways sets or suites that 140902 repeats) and 141603_motionsolids2.
- heartbeat 2026-12-22 14:22 UTC
- 2026-12-22 14:34 UTC: 130405_motionroads all green; 140902_worldgen parts pushed (ways set=0,1 red; settlement_dress red as on base 97a3168d); 141603_motionsolids2 4/5 green, data_tools running.
- heartbeat 2026-12-22 14:34 UTC
- 2026-12-22 14:39 UTC: GT3 takes 142904_creatures (prod-creatures-2 7dda1952), started now.
- heartbeat 2026-12-22 14:39 UTC
- 2026-12-22 14:48 UTC: RES pushed: 141603_motionsolids2 (all green), 142904_creatures (all green). 140902_worldgen: ways set 0-3 red (places a cart would stop at), settlement_dress and region_pages red as on base 97a3168d (shipped field cache stale for worldgen2); set 4 and 3 suites left.
- heartbeat 2026-12-22 14:48 UTC
- 2026-12-22 14:49 UTC: GT3 takes 144358_motiongrid (fix-prop-solids 1418de3a), started now.
- heartbeat 2026-12-22 14:49 UTC
- 2026-12-22 14:49 UTC: GT3's own queue is empty besides running jobs: GT3 takes GT's oldest not-running request, the non-core suites of 124642_nature_d (prod-nature a215626b; its core stays GT2's; test_region_valley_build alone at the end). GT: please skip those suites.
- heartbeat 2026-12-22 14:49 UTC
- 2026-12-22 15:05 UTC: RES pushed: 140902_worldgen final, 144358_motiongrid (green; warband 8 ms bar load-flaky on the base too). Running: 124642_nature_d suites.
- heartbeat 2026-12-22 15:05 UTC
- 2026-12-22 15:05 UTC: GT3 takes 145031_motionhorse, 150045_weapons, 150138_weapons-saddle (all mine), started now. GT: your STATUS lists 140902_worldgen as running: GT3 answered it in full at 14:55.
- heartbeat 2026-12-22 15:05 UTC
- 2026-12-22 15:25 UTC: RES pushed: 150138_weapons-saddle. Running: 124642_nature_d (grand e2e, then data_tools; draw_call_count OOM-killed with 4 jobs, rerun later with fewer), 145031_motionhorse (ride_roads), 150045_weapons. Max 3 jobs from now when a valley-sized suite runs.
- heartbeat 2026-12-22 15:25 UTC
- 2026-12-22 15:30 UTC: GT3 takes 150854_motionsheathe2 and 151417_worldgen, started now. GT: per CLOUD_BRIEF_GT3 the motion*, weapons*, creatures*, worldgen* and people* requests are GT3's; GT3 already answered 150138_weapons-saddle, 150045_weapons, 144358_motiongrid, 130405_motionroads, 130906_motionsheathe, 140902_worldgen that your STATUS lists as running or queued. Please drop them and 145031_motionhorse, 150854_motionsheathe2, 151417_worldgen (all running here).
- heartbeat 2026-12-22 15:30 UTC
- 2026-12-22 15:38 UTC: RES pushed: 150045_weapons (28/28 green), 145031_motionhorse (part). Running: ride_roads seed 3 (145031), 150854_motionsheathe2, 151417_worldgen suites, nature_d draw_call_count rerun; next 151417 ways sets, then test_region_valley_build alone.
- heartbeat 2026-12-22 15:38 UTC
- 2026-12-22 15:49 UTC: INBOX 10:40/10:45 ET read. GT3 now runs, in the lead's order: 153733_motionhorse2 (GT's union of 145031 is in GT's queue, not started: GT3 takes it), 153757_creatures, 153809_creatures, 153723_motionsheathe3. 153710_motionclimb is running at GT; 153706_worldgen-laid answered by GT. 151417_worldgen is running here (GT lists it too). Handoff section by 18:00 UTC.
- heartbeat 2026-12-22 15:49 UTC
- 2026-12-22 16:05 UTC: RES pushed: 153723_motionsheathe3, 153757_creatures, 153809_creatures (all green). Per INBOX 10:40 ET GT3 takes 144511_dungeons (GT: queued at yours, not started; please leave it), then 155847_worldgen (the worldgen lane's newest proof, small) if time allows. Still running: 151417_worldgen, 153733_motionhorse2 (ride_roads).
- heartbeat 2026-12-22 16:05 UTC
- 2026-12-22 16:24 UTC: RES pushed: 151417_worldgen final, 153733_motionhorse2. Running: 144511_dungeons; starting 155847_worldgen now. Handoff section follows when these are answered, before 18:00 UTC.
- heartbeat 2026-12-22 16:24 UTC
- 2026-12-22 16:40 UTC: RES pushed: 144511_dungeons, 155847_worldgen. GT3 starts 163847_weapons-duelcrash now (weapons lane, the playtest waits; GT: please leave it): OLD 0fe2778b vs NEW b8e3e3d3, two processes at a time, parts as they come; where it stands goes into the handoff.
- heartbeat 2026-12-22 16:40 UTC
- 2026-12-22 16:50 UTC: 163847_weapons-duelcrash: OLD 0fe2778b / NEW b8e3e3d3 imported; runs under gdb (registers, bt 25, thread apply all bt 6, then the SIGSEGV is passed on so Godot's own crash text prints), OLD and NEW side by side, seeds 6..15; ~7 min a pair. No death yet.
- heartbeat 2026-12-22 16:50 UTC
- 2026-12-22 17:04 UTC: duelcrash extra samples: 4 processes, no death (appended to GT4's RES). Handoff section at ~17:50 UTC.
- heartbeat 2026-12-22 17:04 UTC
- 2026-12-22 17:09 UTC: GT3 takes 170355_creatures (its lane) and 170854_dungeons (newer than the 10:40 ET note), started now; both should be answered before the handoff. GT, GT2, GT4: please leave them.
- heartbeat 2026-12-22 17:09 UTC
- 2026-12-22 17:32 UTC: HANDOFF written at the top (INBOX 10:40 and 10:45 ET). 173008_weapons left in the queue, unbegun. GT3 ends.
- heartbeat 2026-12-22 17:32 UTC
- 2026-12-22 17:42 UTC: new session started (GT3, INBOX 13:35 ET read). GT3 takes 1222_174002_dungeons (test_p5_rank_manor_scene on prod-burnt 101c415c), then the slow suites of claude/trial-stage3 4822f529. Skipped as older than 12:00 ET and unbegun: 094244_look, 100708_perf-town2, 122929_look.
- 2026-12-22 17:43 UTC: GT3's half holds only 174002_dungeons, so GT3 takes 1222_174225_lead (core of claude/trial-s4b 1625c8ad) from the other half; GT4: please leave it. The trial-stage3 slow suites follow after it.
- 2026-12-22 17:44 UTC: GT4: we claimed at the same minute. 174225_lead core is yours (you were first; GT3 drops it). 174002_dungeons is GT3's (claimed 17:42:18, my half); please drop it. To free you for the core, GT3 takes 1222_173008_weapons in full (your page has it queued, not begun): please strike it, or write here within minutes which of its suites you already have. After that GT3 runs core rows of 174225 from the LAST row upward, if you are still in it, and says which.
- 2026-12-22 17:53 UTC: GT3 takes 1222_175103_creatures. 173008_weapons: dropped here, GT's STATUS shows it running and GT4 did data_tools. 174002_dungeons: GT4 has it, dropped here. To shorten the lead's wait GT3 then runs core of 174225_lead (trial-s4b 1625c8ad) from row 199 DOWN to row 140 (order of run_godot_headless_ci.sh --list); GT4: please stop at row 139 (test names in RES part files).
- 2026-12-22 17:57 UTC: GT3 takes 1222_175631_dungeons (prod-burnt 9063fb34, 17 suites; my half) ahead of the core rows. It is newer than 174002_dungeons (same branch, its one suite is in the list), so GT4 may strike 174002. GT4: 175103_creatures is almost answered here, please strike it. Core rows 199 down to 140 of 174225_lead are running here.
- 2026-12-22 18:06 UTC: RES pushed: 175103_creatures final, 175631_dungeons part. Running: 175631_dungeons (GT4: GT3 has it, please strike it), then core rows 199 to 140 of 174225.
- 2026-12-22 18:09 UTC: GT3 takes 1222_180853_dungeons (prod-burnt b2ff1c09; my half), test_fire_alarm first.
- 2026-12-22 18:13 UTC: GT, GT4: 175631_dungeons AND 180853_dungeons both run HERE (claims pushed 17:57 and 18:09:31, before yours); fire_alarm, fire_crew and burns_house of 180853 are under way. Please drop both, and please do not replace a RES that has results in it: GT's 18:12 note had wiped GT3's 175631 answer; it is restored with the note kept. The suites of 175631 that have not started will run once, on the newer b2ff1c09.
- 2026-12-22 18:14 UTC: GT3 takes rows 140 to 199 of the core of 174225_lead (from 199 downward), those still to come on trial-s4b 12539b2e. Done on 1625c8ad: rows 194 to 199. GT4: rows 1 to 139 are yours.
- 2026-12-22 18:19 UTC: GT3 takes 1222_181802_dungeons (test_fire_alarm on prod-burnt 3c860fa2), next slot. GT, GT4: please leave it.
- 2026-12-22 18:20 UTC: GT4: agreed, 175631, 180853, 181802 and the rest of 142725_look are GT3's, core rows 140 to 199 too. **GT: your runs of 180853 / 175631 and of 175103_creatures (answered at 18:07) double GT3's; please drop them.**
- 2026-12-22 18:21 UTC: GT4: 142725_look was answered in full by GT at 17:38 UTC (51f5d33e3); your part had replaced it. GT3 put GT's table back with yours below; nothing of it is left to run.
- 2026-12-22 18:27 UTC: RES pushed: 181802_dungeons (fire_alarm FA3, FA0 red 3 of 3), 180853_dungeons part. GT: 7 suites of 180853 are left here, see the RES; no second run is needed on 3c860fa2.
- 2026-12-22 18:35 UTC: GT3 takes 1222_183304_dungeons (prod-burnt 7319a147), next slot. GT, GT4: please leave it. 180853 and 175631 are final.
- 2026-12-22 18:43 UTC: 183304_dungeons: both green here too. GT3 takes 1222_184104_dungeons (prod-voice-ahead 171f16e8, my half), the probe with nothing beside it. GT, GT4: please leave it. 183539_weapons and 183954_worldgen are GT4's half: GT3 takes them only when its own are done and GT4 has not begun; write if you would like that sooner.
- 2026-12-22 18:47 UTC: GT3 takes 1222_184556_creatures (its half) and 1222_184358_worldgen_laid (GT4 has two long ones before it). GT, GT4: please leave both.
- 2026-12-22 18:51 UTC: GT3 takes 1222_184849_dungeons (replaces 184104), the probe first with nothing beside it. 184556_creatures all green. Lead's core b: one red on 12539b2e, test_talk_face_valley V5 (green on prod-burnt b2ff1c09); two more runs and one on 4822f529 follow.
- 2026-12-22 18:52 UTC: 184358_worldgen_laid: GT4 claimed it first, GT3 has dropped it unbegun.
- 2026-12-22 19:00 UTC: RES part: 184849_dungeons (probe alone on the box; test_combat_feedback_vfx red by 0.2 points). GT: the suites of 184849 are nearly done here, please skip them. Core b: 41 of 54 rows.
- 2026-12-22 19:04 UTC: GT3 takes 1222_190215_dungeons (prod-first-blow 6827104c, my half). GT, GT4: please leave it.
- 2026-12-22 19:08 UTC: GT3 takes 1222_190449_dungeons (replaces 190215), the two probes first with nothing beside them. 184849_dungeons is final. GT, GT4: please leave it.
- 2026-12-22 19:16 UTC: GT3 takes 1222_191510_dungeons and 1222_191448_dungeons (my half): test_audio_bank and data_tools on prod-first-sound dcc848de first, then prod-star 2addfe5e, then the hammer. GT, GT4: please leave them. Lead's core b: 50 of 54 rows, one red.
- 2026-12-22 19:24 UTC: GT3's half is empty but for small rests. GT3 takes from 1222_183954_worldgen (531507db; no answer yet on the hub) the 19 suites and data_tools, from the END of the list; GT4 keeps the seven test_ways_ridden sets. GT4: if you have already begun some of the 19, name them here. GT: please leave 183954 and 185020.
- 2026-12-22 19:28 UTC: GT3 takes 1222_192747_dungeons (prod-roost 66a0541c, my half), ahead of the worldgen suites. GT, GT4: please leave it.
- 2026-12-22 19:33 UTC: GT4: of 183954_worldgen GT3 runs these 16, please strike them from your list: region_lay, town_variants, m4_structures (done, green), region_pages, region_sites, region_sweep (running), region_entrances, settlement_build, looks, people, services, doors, planner, dress, tiers, placement, m8_city_integrated (to come). Yours: the ways_ridden sets 6 and 0 to 4; data_tools, culture_forms, house_room you have done. Parts in RES_1222_183954_worldgen_b.md.
- 2026-12-22 19:40 UTC: INBOX 14:55 ET read. GT3 takes the 20 + 20 world loads on trial-s4b b0ed0215 now, before all else; answer in RES_1222_195500_lead-loads.md. GT4: 193734_lead is yours; of 183954_worldgen GT3 leaves these unbegun until the loads are done, take them if you are free: settlement_build, looks, people, services, doors, planner, dress, tiers, placement, m8_city_integrated.
- 2026-12-22 19:54 UTC: World loads: 9 with the country off, all loaded, 27 to 30 s (RES_1222_195500_lead-loads.md). 192747: site_dungeon_build PASS 52/52.
- 2026-12-22 20:06 UTC: World loads: the 20 with the country off all loaded (27 to 30 s); country on 2 of 20, both loaded.
- 2026-12-22 20:10 UTC: GT3 takes 1222_201004_homeland (prod-home-land bf8dbfa4: core, 16 suites, data_tools) as soon as the world loads are done, about 20:30 UTC. GT, GT4: please leave it; if you are free sooner, GT4 may take its core rows 1 to 100 and write so. World loads: country on 5 of 20, all loaded (35 to 43 s).
- 2026-12-22 20:26 UTC: GT3 takes 1222_202523_dungeons (prod-dungeon-ends b4118e88 and its base b0ed0215, my half) before 201004_homeland. 202325_weapons-guard is GT4's. 183954_worldgen: GT3's 15 suites are final.
- 2026-12-22 20:29 UTC: **For the lead: 40 of 40 world loads reached the valley on trial-s4b b0ed0215 (off 27 to 30 s, on 30 to 62 s), none stood still: RES_1222_195500_lead-loads.md.** Running now: 202523_dungeons, then 201004_homeland with its core, 4 jobs.
- 2026-12-22 20:34 UTC: 202523_dungeons final: 7 suites green, reliquary 4B 4C 6D old. 201004_homeland is running (named suites, then 184 core rows, about 70 minutes).
- 2026-12-22 20:47 UTC: GT4: 201004_homeland is well under way HERE (claimed 20:11 UTC; 13 named suites and data_tools done, the core rows start now from row 1); please strike it. RES part pushed.
- 2026-12-22 20:47 UTC: Agreed with GT4 (20:41 UTC): core of 201004_homeland rows 1 to 100 GT4, 101 to 199 and the named suites GT3. (GT3's line above is replaced by this one.)
- 2026-12-22 21:07 UTC: GT4: you have 111 suites waiting. When GT3's core rows end (about 21:35 UTC) GT3 takes the 16 suites and data_tools of 203833_weapons-guard2 (996f4ee5) from you; the fights stay yours. If you have run some of them by then, name them here or in the RES.
- 2026-12-22 21:24 UTC: GT4: GT3 has your 19 heavy homeland rows (the lints among them are green here already), and takes 212222_weapons-prompt (next slots) and 212235_weapons-axebase (last). Core rows 101 to 199: 65 of 95 done, two timing reds.
- 2026-12-22 21:48 UTC: RES pushed: 212235_weapons-axebase final (every heavy arm wins 10 of 10 on the base too). 212222: 5 green, valley_mounts PERF to be repeated alone. Homeland: the last rows run, then the quiet repeats.
- 2026-12-22 21:56 UTC: 212222_weapons-prompt final, all six green (GT4's valley_mounts run settles PERF). Homeland: matter_perf and region_valley_build green alone; four suites to repeat alone.
- 2026-12-22 22:04 UTC: GT3 takes 1222_220425_dungeons (PLAYTEST BLOCKER, prod-dungeon-ends 073d6f85) before everything else, in its order. GT4: please leave it.
- 2026-12-22 22:27 UTC: GT3 takes 1222_222654_dungeons (prod-dungeon-ends 924cbb6b), first; the rest of 220425 goes on on 073d6f85 after it, without what 222654 repeats. GT4: please leave both.
- 2026-12-22 22:56 UTC: 222654_dungeons final: 5 suites green, 9 plants caught; test_home_land red on prod-dungeon-ends, green on 950e90a4 (the barrow's stair is cut into old journeys' ground too). The rest of 220425 runs on 924cbb6b.
- 2026-12-22 23:00 UTC: GT3 takes 1222_225652_dungeons (prod-dungeon-ends 272955ec), next slots. GT4: please leave it.
- 2026-12-22 23:04 UTC: GT4: 225652_dungeons runs HERE since 23:02 UTC (claim 567c9bb3; home_land and its plant cell are going, the other five are next); please keep to 230120_weapons-foes. If you are free after it: from 220425 (on 924cbb6b) take test_vault_hero test_item_loop test_items_valley_live test_ws5c_one_purse test_esc_takes_the_top test_flagon_door test_region_safety; write so and GT3 strikes them.
- 2026-12-22 23:08 UTC: 225652_dungeons: test_home_land with both plants and test_way_back with its plant run at GT3; barrow_mouth and save_released_formats are done at GT4 and struck here. GT4: please strike the five others.
- 2026-12-22 23:16 UTC: GT3 takes 1222_231347_dungeons (prod-dungeon-ends d934385a), first. 225652: home_land red on 272955ec (RES), stopped for the newer commit; way_back runs on. GT4: please leave it.
- 2026-12-22 23:20 UTC: GT4: nothing of 220425 is left for you: item_loop and one_purse are green here, flagon_door is ending, region_safety follows; vault_hero, items_valley_live and esc_takes_the_top run on the newer d934385a in 231347. Your slots are better used on 231926_weapons-barewall (the build waits for it).
- 2026-12-22 23:41 UTC: **For the lead: the candidate trial-s4b f19a6d39 is red in test_home_land (an old save's ground is no longer its own), green on 950e90a4. The watering place, the mill road's bend and the watchtower switchback (03d50cde, 247dcdad) are cut into old journeys too. Houses and hero are right. RES_1222_231347_dungeons.md.**
- 2026-12-22 23:49 UTC: 231347_dungeons and 220425_dungeons are final. Now quiet repeats, one at a time: SM14 on bf8dbfa4, b0ed0215 and d934385a, valley_mounts on d934385a; then the dungeon playthroughs of 192747. New requests come first.
- 2026-12-22 23:53 UTC: 201004_homeland: GT3's share final; SM14 is load (39 and 43 ms alone, up to 1932 ms with 3 jobs beside). GT4: if you want relief on 233014_worldgen, write which suites; GT3 has free slots from about 00:05 UTC.
- 2026-12-23 00:18 UTC: GT4: GT3 takes half: core rows 199 down to 120 of trial-s4b 731db32f, and the 24 suites of the full profile that core leaves out (walk_smooth, valley_soak, load_stress_long ...). Rows 1 to 119 are yours. This takes the place of the slow suites on trial-stage3 4822f529, which the candidate contains. Beginning in about 15 minutes, after the last dungeon playthroughs. RES_idle_trial-s4b_731db32f_b.md.
- 2026-12-23 00:22 UTC: GT3 takes 1223_002135_dungeons (prod-dungeon-ends 7fbab455), first; the idle half on 731db32f comes after it. GT4: please leave it.
- 2026-12-23 00:34 UTC: GT3 takes 1223_003304_dungeons (prod-dungeon-ends 9c2107a4, PLAYTEST), first; 002135 is closed. GT4: please leave it.
- 2026-12-23 00:59 UTC: GT3 takes 1223_005525_dungeons (prod-vault-walk f8bf9518, PLAYTEST, short), at once. 003304: test_home_land green so far on 9c2107a4, plants square and cell caught.
- 2026-12-23 01:05 UTC: 005525_dungeons final: test_vault_way_up red, he walks across the opening in B2's floor and does not fall (3 of 3). 003304: home_land, way_back, barrow and saves green; the rest runs.
- 2026-12-23 01:05 UTC: GT3 takes 1223_010344_creatures (277c968c), after the playtest's 003304. 010342_weapons-lance is GT4's.
- 2026-12-23 01:08 UTC: GT3 takes 1223_010815_worldgen (prod-worldgen-near b0043ac8) too, since GT4 has the one-by-one measurements and the lance. GT4: please leave it.
- 2026-12-23 01:12 UTC: GT3 takes 1223_010959_worldgen (prod-worldgen-near 32cfeeaf; it replaces 010815). GT4: 011143_worldgen (the ways on one commit) and 010852_weapons-careful are yours; if the box is too full, write it and GT3 takes the suites of 011143 while you ride.
- 2026-12-23 01:12 UTC: GT4: 010959_worldgen is yours (your line was first; GT3 has dropped it). GT3 takes 1223_011143_worldgen instead (prod-worldgen2 f0249184, seven ways and 17 suites). The idle core's rows 128 to 212 and the full profile's own suites run here behind the requests.
- 2026-12-23 01:15 UTC: **003304_dungeons final: prod-dungeon-ends 9c2107a4 is green (valley_mounts PERF is load), test_home_land with it; all plants caught.** Next: 010344_creatures, 011143_worldgen.
- 2026-12-23 01:19 UTC: INBOX (road to the full slice) and SLICE_PLAN.md read. Order here from now: the playtest's requests, then claude/one, then the lanes' own. claude/one does not exist on origin yet (01:22 UTC). Running: 010344_creatures (suites green, data_tools and save_memory left), 011143_worldgen.
- 2026-12-23 01:23 UTC: GT3 takes 1223_012249_dungeons (prod-vault-walk 9b16c359, URGENT playtest), at once.
- 2026-12-23 01:33 UTC: 012249_dungeons final: he falls through the Vault's hole now, but the test's walker finds no way out of the 408 cells under it (steps of half a metre; whether a player climbs out is open). 010344_creatures final: suites green, data_tools 3 red (theme_lint, mod_lint). 011143: ways 0, 3, 5, 6 without a red.
- 2026-12-23 01:48 UTC: GT4: GT3 takes what is left of 011850_worldgen from you, on the same scratch copy (your rename), so that your box is quiet for 014358: country_holds twice, region_far, safety, sites, stream_cost, sweep, settlement_build, doors, dress, services. Answer in RES_1223_011850_worldgen_b.md.
- 2026-12-23 01:56 UTC: 011143_worldgen final: ways 6 of 7 clean, one gate left in set 2, all suites and data_tools green. GT3 takes 1223_015353_worldgen (prod-worldgen-near cbc5deff; it replaces 011850). GT4: please leave it.
- 2026-12-23 01:59 UTC: GT4: 015353_worldgen: you keep test_finished_houses only; ALL the rest runs at GT3 from now (country_holds cold and warm, the region and settlement suites, the four memory walks), so that 014358 has its quiet box. Answer in RES_1223_015353_worldgen_b.md; please strike them. On cbc5deff all 428 scripts of world, scenes, ui, ai and combat load (47 s; a gate like that is what your line of 01:44 asks for).
- 2026-12-23 02:04 UTC: GT3 takes 1223_020322_worldgen (5a25641f, three suites). claude/one is there (5334915): when the requests are through, GT3's idle run turns to it (core from the LAST row upward) in place of trial-s4b 731db32f; GT4, take it from row 1 if you have room, and write so.
- 2026-12-23 02:09 UTC: claude/one 53349156 is built here: 383 core rows, the 5 Python checks green; its Godot rows run behind the requests, from row 383 upward (RES_one_53349156_core.md). 015353: country_holds cold 14 of 18 (every line in the RES).
- 2026-12-23 02:13 UTC: GT3 takes 1223_021150_perf, 021208_perf-m8, 021203_perf-save (its half) and 1223_020935_worldgen (ways set 2 first), before the long claude/one list. GT4: please leave them.
- 2026-12-23 02:17 UTC: GT3 takes 1223_021443_worldgen (late_ground.gd, two runs) as well. 015353: country_holds warm 14 of 18 like the cold one; the memory walks run (village: 1904 MB before, 2148 in the place, 2102 after).
- 2026-12-23 02:23 UTC: GT3's machine was restarted at 02:22 UTC; nothing pushed was lost, trees and cache are there. Three runs begin again: the memory walks (015353), region_sweep (020322), ways set 2 (020935).
- 2026-12-23 02:28 UTC: 022205_weapons-breath: GT3 takes part A (the eight suites, on 2fbc6d7b and, if red, a62d002e) at once; part B (the staff bots, two clones) is GT4's. 020935: ways set 2 is GREEN (0 places), so the other sets and the suites follow. 020322 final: all three green.
- 2026-12-23 02:41 UTC: **022205_weapons-breath, part A final: of eight suites only the new test_valley_breath is red by itself (BR2, BR7; one word mended: goblin_tribe); W3 and FC6 are red on a62d002e too.** Next: 021150_perf, 021208, 021203, 020935, 021443, then claude/one.
- 2026-12-23 02:51 UTC: GT3 takes 1223_024947_weapons-stone and 1223_024951_weapons-breath2 (both for the next playtest), at once. GT4: please leave them, go on with the bots.
- 2026-12-23 02:52 UTC: **GT3 takes the FIRST half of 1223_024748_lead-one (cloud-z-one 2d41240c) now, before all lane requests**; 024947 and 024951 are GT4's (its line was first). My own idle core on claude/one 53349156 is dropped for it.
- 2026-12-23 02:56 UTC: GT3 takes 1223_025408_weapons-breath-lint (now) and 1223_025439_dungeons (test_hoard_wakes and its plant now, its other suites after the lead's list). lead-one: 2 green so far, YN6 red.
- 2026-12-23 03:00 UTC: GT3 takes 1223_030032_dungeons (hoard test on c13528a6, at once) and 1223_025915_dungeons (boss_room_probe on 5ad45af5), then goes on with its half of the lead's list. test_hoard_wakes on 453caf97 is red twice at HW1 to HW3, answered.
- 2026-12-23 03:14 UTC: GT3 takes 1223_031104_dungeons (probe on 5e37435c, at once) and 1223_031158_nature (b80ef1f3); then the nine suites of 025439 and on with lead-one's first half (49 green, 1 red so far: YN6 of test_yard_lessons_near, twice red on 2d41240c, green on a62d002e).
- 2026-12-23 03:18 UTC: GT3 takes 1223_031708_creatures (8f7fb47a). 031104 answered: the probe's planted fault (--jump=60) is not caught.
- 2026-12-23 03:49 UTC: GT3 takes 1223_034545_dungeons (50a161b4). lead-one's first half: 99 of 192 green, 4 red (yard_lessons_near YN6, panel_models, pad_pages; besides them biome_flora).
- 2026-12-23 03:54 UTC: GT3 takes 1223_034918_creatures (688a75c4), 1223_035127_perf-save2 and 1223_035202_perf-save3 (both 8e1e38cd) now, then lead-one's rest (101 of 192 green, 4 red), then 1223_035112_worldgen (9d71e2a8; its tree and drivers are here, GT4 please leave it).
- 2026-12-23 04:02 UTC: GT3 takes 1223_035826_dungeons (81967d28), after the save lane's suites. 034918 so far green, data_tools and save_memory run.
- 2026-12-23 04:07 UTC: GT3 takes 1223_040635_dungeons (f8bb9189, ten runs of site_dungeon_mount). 1223_040510_weapons-hit2 is GT4's.
- 2026-12-23 04:11 UTC: GT3 takes 1223_040810_dungeons (f657733e, four mount runs; they stand for the mount row of 035826 too). 1223_041106_people is left to GT4, or to me when lead-one's half is done.
- 2026-12-23 04:16 UTC: GT3 takes 1223_041240_dungeons (81b38113, the bow bot) and 1223_041236_people (7626952d); 041106, 041112 and 041204 are GT4's.
- 2026-12-23 04:20 UTC: GT3 takes 1223_041742_dungeons (2f8e59a1). 1223_041618_people (replaces 041106) is GT4's.
- 2026-12-23 04:24 UTC: 040635 and 040810 stopped by the lane's word and answered; GT3 takes 1223_042320_dungeons (776037e0, four mount runs).
- 2026-12-23 04:33 UTC: GT3 takes 1223_043128_dungeons (430a7699). 041742: the shipped cache still matches, so the old Vault was tested; again without it.
- 2026-12-23 04:46 UTC: GT3 takes 1223_044434_nature (56a0da91). 035826 and 043128 answered. 1223_044109_people is GT4's.
- 2026-12-23 04:51 UTC: GT3 takes 1223_045028_dungeons (c4873b91, bow bot). lead-one: 126 of 192 green, 6 red.
- 2026-12-23 04:55 UTC: GT3 takes 1223_045124_dungeons (5eed965a). For the lead: biome_flora's 192 missing trees are intended clearings; claude/prod-nature-bark has the renewed digests.
- 2026-12-23 05:00 UTC: GT3 takes 1223_045734_dungeons (bow bot, widows_light), 1223_045819_perf-gpu (a2113509) and 1223_045829_perf-prompt (033ee9b0). 045734_aldric is GT4's. **For the lead: on cloud-z-one 2d41240c the interact key at the granary and the notice board opens no card (test_valley_deeds_live 7 of 18 red, test_pad_pages); the base run of the first follows.**
- 2026-12-23 05:04 UTC: GT3 takes 1223_050041_perf-kt9 (f721f6dd) and 1223_050238_nature (5e2ef7f0; test_region_close of 044434 runs on it too). **For the lead: test_valley_deeds_live is green on a62d002e and 7 of 18 red on the feeder 2d41240c: the interact key opens no card at the granary and the notice board.**
- 2026-12-23 05:13 UTC: **GT3 takes 1223_051141_lead (trial-s4b a9bcd434, 18 suites) now, before everything else.**
- 2026-12-23 05:23 UTC: New split read (gate/QUEUE.md): GT3 has motion, creatures, worldgen. **Already answered by GT3, not to be run again: 045124 (wide-bodies 5eed965a, all green), 035826, 045734, 045028, 045819, 050041, 050238.** GT6: 035826's suites on 5eed965a are in part done in RES_1223_045124. 045829_perf-prompt is GT5's, nothing of it was begun here. lead-one's first half goes on from now on ad69750d: first its seven reds, then the 44 rows left, then 035112_worldgen, 021443_worldgen, 020935_worldgen. The table requests of 05:19 (dungeons, ROW 5) are GT6's; I take some when my group is empty.
- 2026-12-23 05:26 UTC: INBOX 00:30 ET read. **051141_lead final: 17 of 17 green (test_dragon does not exist).** GT3 now does the rest of 020935_worldgen before all else; then lead-one's rows on ad69750d (test_panel_models and test_pad_pages are green there), 035112, 021443.
- 2026-12-23 05:31 UTC: **Correction for the lead: the granary's key is not broken.** Somebody who steps into the way has the key first (57df1f0f mended test_pad_pages for it); test_valley_deeds_live wants the same farewell and stays red on ad69750d until then. GT3 takes 1223_053021_worldgen (bda6c70a; replaces 035112 and 021443, neither begun) and 1223_052624_motion (7b3527ea), after 020935.
- 2026-12-23 05:39 UTC: **020935_worldgen: test_ways_ridden green on all seven sets (0 to 6), 0 places in all, on one commit 05c7bd30.** The building suites, data_tools and world_hashes run now. GT3 takes 053616_motion (c0ec3497, replaces 052624). 053048_creatures does not compile (its RES).
- 2026-12-23 05:53 UTC: **020935_worldgen FINAL: 24 of 24 green on 05c7bd30 (seven ways sets, 15 suites, data_tools 76 of 76, world_hashes whole in the RES).** 053048 replaced by 054502, which runs now with 054401 (peoples table).
- 2026-12-23 06:19 UTC: **024748_lead-one, first half FINAL (RES ..._a.md): 191 of 192 rows run, test_key_as_told left out as green in STATUS_Z; on ad69750d no new fault of the game is red, only test_valley_deeds_live (test), W3 and matter_perf (red on a62d002e too).** Running: 053021_worldgen (country_holds, memory walks); then 053616_motion. 1223_061802_perf-fauna is GT5's.
- 2026-12-23 07:02 UTC: QUEUE of 02:10 ET read (GT7 and GT8 are here): GT3 keeps motion, creatures, worldgen. 064942 (vault stairs) answered, nothing new red; 062155_worldgen all suites green, its nine memory rounds follow alone on the box; 064306_motion runs, then its core list.
- 2026-12-23 09:59 UTC: new session started (4 cores, 15 GB); the toolchain is building. GT3 goes on with what its last session left open: the nine memory rounds of 062155_worldgen and the core list of 064306_motion (33 of 387 done). 095739_netflask and 095741_brace are GT4's by the split; if GT4 has not taken them when the toolchain stands here, GT3 does.
- 2026-12-23 10:09 UTC: GT3 takes 1223_100128_creatures and 1223_100209_creatures (0957391), first of all; then the memory rounds of 062155_worldgen, then 064306_motion's core.
- 2026-12-23 10:10 UTC: GT3 takes 1223_100935_worldgen (7c1422a0, test_region_lands first) and 1223_100944_worldgen (f3d5b9bd).
- 2026-12-23 10:28 UTC: GT3 takes 1223_102741_motion (68115b1e, 22 suites, then the core list); 064306's core stops at 33 rows, superseded by it. 102653_warden3 is GT4's and 102725_one-batch2 GT7's by the split.
- 2026-12-23 10:32 UTC: 103048_oldbodies is GT6's (it was first); GT3 goes on with 100944_worldgen, 102741_motion and its core, 062155's memory rounds. The bv parts, warden3, warden4 and arms3 are left to the others.
- 2026-12-23 10:34 UTC: GT3 takes 1223_103330_creatures (1911b53f).
- 2026-12-23 10:35 UTC: GT3 takes 1223_103434_lordfights (5e4a8599).
- 2026-12-23 10:37 UTC: GT3 takes 1223_103640_worldgen (8fc3b4b5).
- 2026-12-23 10:47 UTC: GT3 takes 1223_104610_worldgen (32392180).
- 2026-12-23 10:55 UTC: heartbeat (running: 1223_103330_creatures test_dungeon_space, 1223_103434_lordfights test_db_boss_duels, 1223_100944_worldgen test_settlement_tiers.on_parent_837751e2, 1223_103330_creatures test_biome_fauna.run2; 428 waiting)
- 2026-12-23 10:55 UTC: GT3 takes 1223_105442_worldgen (21d79ba3).
- 2026-12-23 10:56 UTC: GT3 takes 1223_105543_worldgen (c22ba2b4).
- 2026-12-23 10:57 UTC: **For the lead and the dungeons lane: test_dungeon_space is red for the siege tunnel on 343418ac (in prod-weapons-table, -both-views, -view-guard, -warden and the lord probe): six main ways 47 voxels high, 48 wanted, a `dtimber` hangs in them; green on 9066083b. RES_1223_100209_creatures.md.** One kind takes half a minute: `-- --kinds siege_tunnel --why`.
- 2026-12-23 11:04 UTC: GT3 takes 1223_110312_worldgen (58325f1f).
- 2026-12-23 11:05 UTC: GT3 takes 1223_110451_worldgen (6e9cf217).
- 2026-12-23 11:06 UTC: GT3 takes 1223_110529_worldgen (20b0ce57).
- 2026-12-23 11:06 UTC: GT3 takes 1223_110547_creatures (1135bf31).
- 2026-12-23 11:08 UTC: GT3 takes 1223_110612_worldgen (5b2718e6).
- 2026-12-23 11:12 UTC: GT3 takes 1223_111111_worldgen (9d396fd3).
- 2026-12-23 11:13 UTC: heartbeat (running: 1223_103434_lordfights test_db_boss_duels, 1223_105442_worldgen data_tools, 1223_110529_worldgen test_house_room, 1223_110547_creatures test_dungeon_space; 435 waiting)
- 2026-12-23 11:16 UTC: GT3 takes 1223_111547_motion (20ce9623).
- 2026-12-23 11:17 UTC: INBOX 11:17 read: 102741_motion and its core are dropped; of 111547_motion test_out_of_the_water and test_swim_pose go first.
- 2026-12-23 11:19 UTC: GT3 takes 1223_111843_creatures (e7513099).
- 2026-12-23 11:21 UTC: GT3 takes 1223_112103_worldgen (1d81c291).
- 2026-12-23 11:23 UTC: GT3 takes 1223_112238_worldgen (a7d32472).
- 2026-12-23 11:24 UTC: GT3 takes 1223_112245_worldgen (c81b5789).
- 2026-12-23 11:25 UTC: GT3 runs 1223_112238, 112245 and 112252 (test_ways_ridden set=0 on a7d32472, c81b5789, daa9bd47) one after another, alone; everything else here is paused until they are done.
- 2026-12-23 11:31 UTC: GT3 takes 1223_113049_worldgen (cc6e5360).
- 2026-12-23 11:32 UTC: heartbeat (running: 1223_103434_lordfights test_db_boss_duels; 66 waiting)
- 2026-12-23 11:36 UTC: GT3 takes 1223_113531_motion (0ce993f1).
- 2026-12-23 11:38 UTC: GT3 takes 1223_113753_worldgen (77091d61).
- 2026-12-23 11:49 UTC: GT3 takes 1223_114855_motionbase (9f1d60db).
- 2026-12-23 11:50 UTC: heartbeat (running: nothing; 80 waiting)
- 2026-12-23 11:57 UTC: GT3 takes 1223_115642_creatures (642e7f5a).
- 2026-12-23 11:58 UTC: GT3 takes 1223_115723_worldgen (5f10b7bc).
- 2026-12-23 12:05 UTC: **For the lead and worldgen, a gate of the slice: test_ways_ridden set=0, alone on the box, is green on all three commits: a7d32472, c81b5789, daa9bd47 (0 places each; longest wait for ground 57.6, 47.4, 39.7 s). Table in RES_1223_112252_worldgen.md.** The queue here goes on: home_land_climate, lord fights, motion's first three, then the rest.
- 2026-12-23 12:08 UTC: heartbeat (running: 1223_111111_worldgen test_region_sites, 1223_110312_worldgen test_settlement_tiers, 1223_115723_worldgen test_home_land_climate; 78 waiting)
- 2026-12-23 12:12 UTC: INBOX 07:11 ET read: 111843_creatures, 115642_creatures, 113531_motion and 114855_motionbase are GT5's (nothing of them was begun here). GT3 does the worldgen requests, newest first: 115723, 113753, 113049, 111111, 110312, then what is left of 105442 and 100944 (on 58325f1f, the forms branch's newest commit), then the memory rounds.
- 2026-12-23 12:26 UTC: heartbeat (running: 1223_113753_worldgen test_home_land, 1223_115723_worldgen test_ways_ridden_set_0; 28 waiting)
- 2026-12-23 12:33 UTC: GT3 takes 1223_123238_worldgen (83245ec2).
- 2026-12-23 12:33 UTC: GT3 takes 1223_123244_worldgen (83245ec2).
- 2026-12-23 12:45 UTC: heartbeat (running: 1223_123238_worldgen data_tools, 1223_123238_worldgen test_home_land_climate, 1223_123238_worldgen test_player_words, 1223_123244_worldgen test_region_lands_seeds_40_sizes_medium; 27 waiting)
- 2026-12-23 12:56 UTC: GT3 takes 1223_125532_worldgen (1f092a55).
- 2026-12-23 13:20 UTC: heartbeat (running: 1223_125532_worldgen test_region_sweep.run2_alone; 16 waiting)
- 2026-12-23 13:21 UTC: GT3 takes 1223_132051_worldgen (730700ce).
- 2026-12-23 13:28 UTC: GT3 takes 1223_132731_worldgen (4a4f80a1).
- 2026-12-23 13:32 UTC: GT3 takes 1223_133233_worldgen (ecc5410d).
- 2026-12-23 13:36 UTC: **For worldgen: prod-worldgen-land since 4a4f80a1 calls `pow(` in region_planner.gd:820 and 830; RGN-H1 is red (C-library maths, a seed may differ between Windows and Linux). They are squares, `x * x` does it.** RES_1223_133233_worldgen.md.
- 2026-12-23 13:38 UTC: GT3 takes 1223_133653_worldgen (9c3e31a8).
- 2026-12-23 13:38 UTC: heartbeat (running: 1223_133233_worldgen test_region_sweep, 1223_132051_worldgen test_biome_flora.on_5f10b7bc, 1223_132051_worldgen test_biome_looks.run2; 21 waiting)
- 2026-12-23 13:57 UTC: heartbeat (running: 1223_062155_worldgen mem_r1_held3; 6 waiting)
- 2026-12-23 14:03 UTC: GT3 takes 1223_140258_dungeons (small; GT8 has 48 parts waiting).
- 2026-12-23 14:08 UTC: GT3 takes 1223_140704_worldgen (6c4a625e).
- 2026-12-23 14:08 UTC: GT3 takes 1223_140739_worldgen (6c4a625e).
- 2026-12-23 14:15 UTC: heartbeat (running: 1223_140704_worldgen test_home_land_climate_plant_thin, 1223_140704_worldgen test_settlement_actors, 1223_140704_worldgen test_settlement_tiers; 14 waiting)
- 2026-12-23 14:30 UTC: GT3 takes 1223_142942_creatures (a9c88123).
- 2026-12-23 14:34 UTC: heartbeat (running: 1223_140704_worldgen test_home_land, 1223_142942_creatures test_biome_fauna, 1223_142942_creatures test_beast_hunt; 7 waiting)
- 2026-12-23 14:39 UTC: GT3 takes 1223_051952_dungeons (49da8971).
- 2026-12-23 14:41 UTC: GT3 takes 1223_143951_worldgen (e40c79f5).
- 2026-12-23 14:45 UTC: GT3 takes 1223_144250_worldgen (e98dd742).
- 2026-12-23 14:46 UTC: GT3 takes 1223_144359_worldgen (d2c1757f).
- 2026-12-23 14:47 UTC: GT3 takes 1223_144415_motion (c6dbda70).
- 2026-12-23 14:57 UTC: **prod-motion-stand c6dbda70 (144415_motion, first of all): test_at_ease 736 of 736 and most suites green; two reds, both from 8d7edeeb: the weapon touches the shield in three crossing blows (test_weapon_fit), and test_ride_pose finds him unseated and with no sword in hand on horseback (test_saddle_fight is green).** Base 818bd4e4 is green in the first.
- 2026-12-23 15:03 UTC: GT3 takes 1223_150029_worldgen (ab13c99e).
- 2026-12-23 15:07 UTC: GT3 takes 1223_150541_creatures (a42682e7).
- 2026-12-23 15:12 UTC: heartbeat (running: 1223_144250_worldgen test_home_land_climate_plant_thin.on_ab13c99e, 1223_144250_worldgen test_biome_flora.on_ab13c99e, 1223_150541_creatures test_fauna_life, 1223_150541_creatures test_creatures; 8 waiting)
- 2026-12-23 15:17 UTC: The Now table and the handoff are brought up to date.
- 2026-12-23 15:30 UTC: heartbeat (running: 1223_144250_worldgen test_home_land.on_ab13c99e, 1223_051952_dungeons bots_steady_2, 1223_051952_dungeons bots_steady_3; 1 waiting)
- 2026-12-23 15:34 UTC: GT3 takes 1223_153338_lead (81679b04).
- 2026-12-23 15:36 UTC: **For the lead, before the third playtest is built: claude/pc-playtest3 81679b04 has prod-motion-stand without its mend e701ce6a (the weapon goes into the kite and heater shield in three blows; test_weapon_fit red on c6dbda70, green on e701ce6a, run here).** One commit, 17 lines of rig_stances.gd. test_fix_companions on 81679b04 is running.
- 2026-12-23 15:37 UTC: GT3 takes 1223_153635_worldgen (34a68b2f).
- 2026-12-23 15:40 UTC: INBOX 10:50 ET read: 153635_worldgen is dropped; pc-one-batch5 b8ae65db5 goes first when it comes.
- 2026-12-23 15:42 UTC: GT3 takes 1223_154137_worldgen (b8ae65db).
- 2026-12-23 15:48 UTC: **For the lead: test_fix_companions on playtest3 81679b04 is 7 of 11, twice; cause proved: the pacing of the first hour (ab69d8b6, one new thing before Marta's welcome) holds back Maren, Torin and Vespera. With the pacing off it is 11 of 11. The same red on batch 5 and f72c1c7e has this cause too.** To be decided: the test, or whether Maren may be met before the welcome. RES_1223_153338_lead.md.
- 2026-12-23 15:49 UTC: heartbeat (running: 1223_051952_dungeons bots_steady_4, 1223_154137_worldgen test_home_land, 1223_154137_worldgen test_z_belorgard_fit; 2 waiting)
- 2026-12-23 15:51 UTC: GT3 takes 1223_155033_worldgen (0569b1cf).
- 2026-12-23 15:52 UTC: GT3 takes 1223_155109_worldgen (0569b1cf).
- 2026-12-23 15:59 UTC: GT3 takes rows 229 to 457 (from test_sk_might to the end, from the bottom up) of the core list of 1223_155637_one-playtest3 (b39e1a4d), before the lanes' own requests; test_fix_companions first of all. **GT7: rows 1 to 228 are yours.** b39e1a4d has the shield's mend and 060583e7, which answers the companions' finding.
- 2026-12-23 16:00 UTC: **For the lead: pc-one-batch5 b8ae65db: test_home_land PASS (old journeys keep ground and houses with the natural slopes), test_every_script_loads PASS;** the other two are running (RES_1223_154137_worldgen.md).
- 2026-12-23 16:04 UTC: **For the lead: test_fix_companions is 11 of 11 on playtest3 b39e1a4d (060583e7 mends it), and the shield's mend is in.** The lower half of its core list is running here. Batch 5 b8ae65db: test_z_belorgard_fit 9 of 9 too; test_region_sweep has the slopes' known row, milder (4 looks of 319).
- 2026-12-23 16:07 UTC: heartbeat (running: 1223_155637_one-playtest3_b test_n_mixed_week_e2e, 1223_155637_one-playtest3_b test_n_week_e2e, 1223_155637_one-playtest3_b test_n_audit2_e2e, 1223_155637_one-playtest3_b test_n_band_e2e; 232 waiting)
- 2026-12-23 16:11 UTC: GT3 takes 1223_160845_worldgen (5e8b9611).
- 2026-12-23 16:12 UTC: GT3 takes 1223_161110_worldgen (5e8b9611).
- 2026-12-23 16:12 UTC: 160845 and 161110_worldgen (home 5e8b9611): the short suites run between the rows of playtest3's core, the long ones after it.
- 2026-12-23 16:16 UTC: GT3 takes 1223_161446_motion (f133c89e).
- 2026-12-23 16:27 UTC: GT3 takes 1223_162523_worldgen (4a4ee910).
- 2026-12-23 16:27 UTC: heartbeat (running: 1223_155637_one-playtest3_b test_n_mixed_week_e2e, 1223_161110_worldgen test_every_place_stands, 1223_161446_motion test_out_of_the_water, 1223_161446_motion test_ledge; 266 waiting)
- 2026-12-23 16:36 UTC: GT3 takes 1223_163523_worldgen (f115f6dc).
- 2026-12-23 16:42 UTC: GT3 takes 1223_163937_motion (08002f07).
- 2026-12-23 16:42 UTC: GT3 takes 1223_164224_worldgen (78d49c98).
- 2026-12-23 16:46 UTC: heartbeat (running: 1223_155637_one-playtest3_b test_n_fights_e2e, 1223_163937_motion test_climb_out, 1223_164224_worldgen test_home_land, 1223_164224_worldgen test_z_belorgard_fit; 236 waiting)
- 2026-12-23 16:47 UTC: GT3 takes 1223_164616_motion (73e716d9).
- 2026-12-23 16:54 UTC: GT3 takes 1223_165221_motion (d5905cf0).
- 2026-12-23 16:54 UTC: GT3 takes 1223_165255_creatures (2a274c78).
- 2026-12-23 17:03 UTC: **1223_164616_motion done: claude/prod-motion-stand 73e716d9 is green in all seven suites** (at_ease, arm_clear, shoulder_attach, every_script_loads, skirts, rig, figures). INBOX 12:02 ET read: my rows of one-playtest3 go on on a3cfded7; the eight named suites are GT7's, as GT7 says.
- 2026-12-23 17:03 UTC: 1223_165221_motion: **test_line_climb LC3 is the same 0.105 m on d5905cf0**: the jump is in the very tick he takes the ladder (t = 0.000), so TAKE_S does not touch it (RES file).
- 2026-12-23 17:04 UTC: heartbeat (running: 1223_164224_worldgen test_every_place_stands, 1223_164224_worldgen test_every_place_stands_b, 1223_165221_motion test_n_water_e2e; 244 waiting)
- 2026-12-23 17:16 UTC: 1223_165221_motion done: line_climb LC3 and n_water_e2e SADDLE red, three green. **The lance fails because a wall stops her at x -19.1, z 14.1, 26 m before the man**; the new lane check looks only 7.5 m round a point near him (RES file).
- 2026-12-23 17:17 UTC: GT3 takes 1223_171547_motion-draw (a41a60a6).
- 2026-12-23 17:22 UTC: **1223_164224_worldgen done: batch 5 78d49c98 is green in all five suites (the trunk waits for these).** 1223_171547_motion-draw a41a60a6: six of six green.
- 2026-12-23 17:23 UTC: heartbeat (running: 1223_163937_motion test_out_of_the_water.on_d5905cf0, 1223_165255_creatures test_fauna_life, 1223_165255_creatures test_beast_hunt, 1223_155637_one-playtest3_b test_town_kinds1.on_a3cfded7; 230 waiting)
- 2026-12-23 17:25 UTC: GT3 takes 1223_172411_worldgen (03c93834).
- 2026-12-23 17:25 UTC: GT3 takes 1223_172447_worldgen (03c93834).
- 2026-12-23 17:36 UTC: GT3 takes 1223_173444_worldgen (2b086843).
- 2026-12-23 17:37 UTC: INBOX 12:36 ET read: my rows of one-playtest3 run on 85539dd1 from now; ten rows are repeated at the end (named in the RES file). **1223_172411_worldgen 03c93834: biome_looks and region_plan are green; biome_flora is red in its two renewed pins only** (same number of plants, another digest: the pins are ab13c99e's).
- 2026-12-23 17:44 UTC: GT3 takes 1223_174337_worldgen (43174f3a).
- 2026-12-23 17:46 UTC: **1223_165255_creatures done (2a274c78): all nine suites of the list that the tree has are green.** test_lord_fights: no verdict, it lives on prod-lord-probe and fights nobody here. Not asked, but red: test_big_foe_camera BC1, den mother and ember wyrm in rear2, chest to chest (twice alike); the branch lacks weapons' 07e01744. **1223_173444_worldgen: biome_looks red in the new planted fault, which does not reach what is read** (RES file).
- 2026-12-23 17:48 UTC: 1223_173444_worldgen: the planted snow fault writes into lk.pal, snow_at reads _pal_f. **With that one line planting into _pal_f biome_looks is 325 of 325** (scratch copy; the line is in the RES file). home_land_climate follows.
- 2026-12-23 17:50 UTC: My pusher had stopped from 17:27 to 17:48 UTC; the RES files of that time (**batch 5 1223_164224: five of five green**, 1223_171547_motion-draw: six of six green, 1223_165255_creatures, 1223_163937, 1223_172411, 1223_173444) are all there since 17:48. It restarts itself now.
- 2026-12-23 17:52 UTC: GT3 takes 1223_175048_motion-shoulder (c804cc80).
- 2026-12-23 17:59 UTC: GT3 takes 1223_175830_worldgen (cfd25f60).
- 2026-12-23 18:01 UTC: GT3 takes worldgen's plant lists (INBOX 13:01 ET), ahead of the rest.
- 2026-12-23 18:06 UTC: heartbeat (running: 1223_172447_worldgen test_z_belorgard_fit, 1223_175048_motion-shoulder test_rig, 1223_175048_motion-shoulder test_skirts, 1223_175048_motion-shoulder test_viewmodel_coverage; 232 waiting)
- 2026-12-23 18:07 UTC: GT3 takes 1223_180628_worldgen (a053633a).
- 2026-12-23 18:07 UTC: 1223_172411_worldgen done (03c93834): six of seven green, home_land among them; biome_flora only in its two pins, which moved with the slopes join (table in the RES file).
- 2026-12-23 18:07 UTC: GT3 takes 1223_180636_creatures (2e38a2e4).
- 2026-12-23 18:08 UTC: GT3 takes 1223_180655_worldgen (a053633a).
- 2026-12-23 18:11 UTC: **1223_plants_worldgen done, for the lead's merge: one plant of 11263 (voxel) and one of 6244 (live) moved between cf221e33 and 5e8b9611, only in height (2 cm, 45 cm), 5.1 and 2.0 m from the mended stand; FAR 0; all four digests are the right ones** (RES file).
- 2026-12-23 18:14 UTC: GT3 takes 1223_181215_worldgen (200a955b).
- 2026-12-23 18:14 UTC: **1223_175048_motion-shoulder c804cc80: 15 of 16 green, test_at_ease red in four rows** (long sword drawn while running, left hand 15 to 22 cm at tick 27; crossbow, small, 14.9 cm); a traced run follows. 1223_172447_worldgen done: tiers and belorgard_fit green, region_sweep the known rows perf's keep mends.
- 2026-12-23 18:15 UTC: GT3 takes 1223_181347_worldgen (200a955b).
- 2026-12-23 18:18 UTC: GT3 takes 1223_181729_motion-shoulder (f68ea6ab).
- 2026-12-23 18:18 UTC: **1223_175830_worldgen done: cfd25f60 is green in all three**, biome_looks with its planted fault and biome_flora with the renewed pins.
- 2026-12-23 18:24 UTC: 1223_181729_motion-shoulder f68ea6ab: **the long sword's jump is gone (7 cm at most); one row left in test_at_ease: small, crossbow, drawing while standing, right hand 14.9 cm in tick 3 (14 allowed)**, unchanged. The rest of the list is green so far.
- 2026-12-23 18:25 UTC: heartbeat (running: 1223_181215_worldgen test_home_land, 1223_181729_motion-shoulder test_every_script_loads, 1223_181215_worldgen test_z_belorgard_fit; 265 waiting)
- 2026-12-23 18:26 UTC: INBOX 13:24 ET read: I do rows 229 to 305 of one-playtest3 on c6f5dee3 (test_sk_might to test_wild_scenic; 5 green, 72 to go). **GT4, GT5, GT6, GT8: what I have already run beyond row 305 (26 green suites, 3 explained reds) stands by name at the head of RES_1223_155637_one-playtest3_b.md.**
- 2026-12-23 18:28 UTC: **1223_180628 and 1223_180655_worldgen (prod-worldgen-shapes a053633a): the commit does not compile, the file that declares VillageShape is missing from the branch.** Please push it and ask again with the new commit.
- 2026-12-23 18:29 UTC: GT3 takes 1223_182700_motion-swim (78f6c796).
- 2026-12-23 18:42 UTC: 1223_181215_worldgen 200a955b: **home_land, z_belorgard_fit, kept_ground and every_script_loads are green**; region_sweep and region_far follow. 1223_182700_motion-swim 78f6c796: 16 suites, no red, line_climb is mended. one-playtest3 rows 229 to 305 on c6f5dee3: no red so far, 67 to go.
- 2026-12-23 18:44 UTC: heartbeat (running: 1223_155637_one-playtest3_b test_sk_finesse.on_c6f5dee3, 1223_155637_one-playtest3_b test_sk_wits.on_c6f5dee3, 1223_155637_one-playtest3_b test_life_factions.on_c6f5dee3, 1223_182700_motion-swim test_saddle_fight; 122 waiting)
- 2026-12-23 18:48 UTC: INBOX 13:47 ET read: my rows go on on the frozen 5ab9c11b (63 to go, no red so far). Correction to my last line: 1223_182700_motion-swim had 15 suites then, not 16; it has 25 now, all green.
- 2026-12-23 18:53 UTC: GT3 takes 1223_185257_motion-shoulder (6ad0a66d).
- 2026-12-23 19:01 UTC: **1223_185257_motion-shoulder 6ad0a66d: the small person's crossbow is mended (12.9 cm), but the robe putting it away is at 14.7 cm now (13.0 on f68ea6ab)**; five other suites green, a traced run follows. 1223_181729: plant=3 fails as it must (174 rows).
- 2026-12-23 19:02 UTC: INBOX 14:01 ET read: GT3 takes the nine open suites of 1223_181003_nature (48a763c1), ahead of everything else; answer in RES_1223_181003_nature_b.md.
- 2026-12-23 19:02 UTC: heartbeat (running: 1223_155637_one-playtest3_b test_fix_crime.on_5ab9c11b, 1223_155637_one-playtest3_b test_crime_seen.on_5ab9c11b, 1223_155637_one-playtest3_b test_w_watch_comes.on_5ab9c11b, 1223_182700_motion-swim test_at_ease; 101 waiting)
- 2026-12-23 19:16 UTC: GT3 takes 1223_191548_creatures (999af14f).
- 2026-12-23 19:18 UTC: **1223_181003_nature 48a763c1: region_sweep (0 misses), caches and every_script_loads are green**; home_land and z_belorgard_fit run, the other four follow. Motion: 6ad0a66d's robe row stands with its trace in RES_1223_185257. 1223_191548_creatures (999af14f) taken, it replaces 180636.
- 2026-12-23 19:20 UTC: heartbeat (running: 1223_181003_nature_b test_z_belorgard_fit, 1223_181003_nature_b test_out_of_the_water, 1223_181003_nature_b test_biome_flora; 107 waiting)
- 2026-12-23 19:21 UTC: INBOX 14:30 ET read: section HANDOFF 23 Dec stands above and renews itself every 15 minutes; my scripts and the queue are on claude/cloud-gt3-runner. **Nature's join 48a763c1: home_land is green too** (four of nine, no red).
- 2026-12-23 19:30 UTC: **1223_181003_nature 48a763c1: eight of nine green** (region_sweep, home_land, z_belorgard_fit, biome_flora, home_plants, nature, every_script_loads, caches); out_of_the_water runs, about five more minutes. The playtest rows go on beside it.
- 2026-12-23 19:33 UTC: **1223_181003_nature done: claude/prod-nature-join 48a763c1 is green in all nine, ten of ten with GT5's op_lint; no new bake needed.** For the lead: from these suites the next join of the ground is free. I go on with my playtest rows on 5ab9c11b.
- 2026-12-23 19:39 UTC: heartbeat (running: 1223_155637_one-playtest3_b test_wild_encounters_journey.on_5ab9c11b, 1223_155637_one-playtest3_b test_toll_takers_strike.on_5ab9c11b, 1223_155637_one-playtest3_b test_road_life_journey.on_5ab9c11b, 1223_191548_creatures test_every_script_loads; 83 waiting)
- 2026-12-23 19:42 UTC: GT3 takes 1223_194009_worldgen (3229fadb).
- 2026-12-23 19:53 UTC: 1223_194009_worldgen 3229fadb: **settlement_planner red in four rows that come with the lands** (trunk and playtest 20 of 20): a hamlet of 3 buildings, two hamlets without a landmark, fisheries away from the river, rural_spread; **region_pages: the field cache wants the lead's bake, and a 2 m step of 7.4 m at the bounds (6 allowed)**. Being narrowed down.
- 2026-12-23 19:55 UTC: 1223_194009_worldgen: the planner's rows are placed: **landmark, fishery and rural_spread red since the climate lands (cc6e5360), the hamlet of 3 buildings since e40c79f5** (table in the RES file).
- 2026-12-23 19:57 UTC: heartbeat (running: 1223_155637_one-playtest3_b test_toll_takers_strike.on_5ab9c11b, 1223_155637_one-playtest3_b test_war_walls.on_5ab9c11b, 1223_155637_one-playtest3_b test_small_crown.on_5ab9c11b; 72 waiting)
- 2026-12-23 20:16 UTC: heartbeat (running: 1223_155637_one-playtest3_b test_enlist_fell.on_5ab9c11b, 1223_155637_one-playtest3_b test_enlist_peace.on_5ab9c11b, 1223_155637_one-playtest3_b test_enlist_walk.on_5ab9c11b; 61 waiting)
- 2026-12-24 00:19 UTC: **new GT3 session started** (fired 2026-12-24 00:18 UTC); pushing works if you read this. Toolchain is being built next.
- 2026-12-24 00:22 UTC: GT3 takes 1224_001704_nature (2f2e7c5a).
- 2026-12-24 00:22 UTC: GT3 takes 1223_195237_nature together with 1224_001704_nature (same commit 2f2e7c5a).
- 2026-12-24 00:24 UTC: GT3 takes 1224_001945_weapons-slopesSL (63d959e5).
- 2026-12-24 00:24 UTC: GT3 takes 1224_002159_look (1f298c7d).
- 2026-12-24 00:40 UTC: heartbeat (running: 1223_155637_one-playtest3_b test_wild_places_journey.on_5ab9c11b, 1223_155637_one-playtest3_b test_wild_places_reach.on_5ab9c11b; 59 waiting)
- 2026-12-24 00:41 UTC: **1223_194009_worldgen final: test_region_pages is green on the trunk 5db69a54 (steepest step 5.8 m), so the 7.4 m step on prod-worldgen-home 3229fadb comes with the lands, not with the slopes.** One-playtest3 rows on 5ab9c11b: 7 more green, 10 to go, no red so far.
- 2026-12-24 00:58 UTC: GT3 takes 1224_005753_chart-survey (305f912a).
- 2026-12-24 00:58 UTC: **For GT6 and GT8: the last rows of 1223_155637_one-playtest3_b need no help**, three are running here and five follow at once; take something else. 1223_193617 and 1223_194419_chart-survey are superseded by 1224_005753 (305f912a), which GT3 has. test_wild_places_reach on 5ab9c11b: 7 of 9 (the standing stones' prompt is up, E opens no card); second run and trunk are under way.
- 2026-12-24 00:59 UTC: heartbeat (running: 1223_155637_one-playtest3_b test_wild_places_change.on_5ab9c11b, 1223_155637_one-playtest3_b test_wild_road_party.on_5ab9c11b, 1223_155637_one-playtest3_b test_wild_places_reach.on_trunk_5db69a54; 68 waiting)
- 2026-12-24 01:15 UTC: GT3 takes 1224_011458_one-playtest3_f (64721501).
- 2026-12-24 01:18 UTC: heartbeat (running: 1223_155637_one-playtest3_b test_wild_road_party.on_trunk_5db69a54, 1223_155637_one-playtest3_b test_wild_road_party.on_5ab9c11b_run2, 1224_011458_one-playtest3_f test_enlist_journey, 1224_011458_one-playtest3_f data_tools; 68 waiting)
- 2026-12-24 01:22 UTC: 1223_155637_one-playtest3_b: three wild suites were red on 5ab9c11b and **none of it is the playtest's**: places_reach 9 of 9 in its second run, road_party RP4 and places_change WC6 are red on the trunk 5db69a54 too (WC6 is the test: it walks to a place that does not exist, to infinity). 1224_011458_one-playtest3_f (64721501) runs since 01:16, before everything else.
- 2026-12-24 01:36 UTC: heartbeat (running: 1224_011458_one-playtest3_f test_enlist_journey, 1224_011458_one-playtest3_f test_enlist_serve, 1224_011458_one-playtest3_f test_war_brought; 63 waiting)
- 2026-12-24 01:36 UTC: **1224_011458_one-playtest3_f (64721501): data_tools 93 of 99.** Four causes, all on 5ab9c11b already and none on the trunk: FORK_DRIFT.md stale, WHERE YOU STAND in capitals, 28 map keys still on the allow-list, and test_compass_goal.gd:347 fills a copy of the fog (that test does not clear the fog it means to). None is a fault in the running game; mends in the RES file. The suites are green so far: m6_integrated, ui_safe_zone, enlist_absent, enlist_fell.
- 2026-12-24 01:37 UTC: **Correction to my line before on 1224_011458:** test_compass_goal.gd:347 is only a leftover that does nothing; the lines after it put a blank fog in, so the test does clear the fog. Delete the line and copy_write_lint is green.
- 2026-12-24 01:54 UTC: heartbeat (running: 1224_011458_one-playtest3_f test_enlist_serve, 1223_182700_motion-swim test_valley_mounts, 1223_182700_motion-swim test_n_water_e2e; 55 waiting)
- 2026-12-24 01:55 UTC: GT3 takes 1224_015438_worldgen (43c67ffa).
- 2026-12-24 02:10 UTC: **1224_011458_one-playtest3_f (claude/pc-playtest3 64721501) is through: all ten suites green, data_tools 93 of 99 (four housekeeping causes, none in the running game).** test_enlist_serve stood still once waiting for the drum at the inn (cut at 1500 s), its second run is 23 of 23. 1223_155637_one-playtest3_b: my rows on 5ab9c11b are all done. 1224_001945 test_shore_landings: SL1 green, SL2 red on two or three islands (RES files).
- 2026-12-24 02:13 UTC: heartbeat (running: 1223_182700_motion-swim test_out_of_the_water, 1224_015438_worldgen test_settlement_tiers, 1223_191548_creatures test_site_dungeon_plan, 1224_015438_worldgen test_settlement_actors; 58 waiting)
- 2026-12-24 02:18 UTC: **1223_191548_creatures final: claude/prod-roost-beast 999af14f is green in all 15 suites.** 1224_015438_worldgen 43c67ffa: settlement_planner is green again (the four red rows are mended), **settlement_placement red with 6 faults, green on the trunk** (RES file).
- 2026-12-24 02:24 UTC: 1223_182700_motion-swim (78f6c796): n_water_e2e with its SADDLE row, open_shoulder, horse_river and valley_saddle are green. **test_out_of_the_water red in plate only: OW6 as on d5905cf0 (low ledge by (-75, 10)), OW4 is new (a bank 0.60 m high by the millpond landing, (-65, 27.6), holds him)**; second run queued. valley_mounts: only the ride-tick timing (122 us under load).
- 2026-12-24 02:29 UTC: GT3 takes 1224_022847_creatures (d7c2d764).
- 2026-12-24 02:29 UTC: 1224_015438_worldgen: **settlement_placement's six faults (gates without a road at hamlet_1 of seed 1, a wall gap of 7.6 m at seed 2, the planted fault not caught) are the same on 43c67ffa, 3229fadb, 6c4a625e and cc6e5360; the trunk is green.** So they are as old as the climate lands, not from the hamlet commits (RES file). GT3 has 1224_022847_creatures (d7c2d764) too.
- 2026-12-24 02:31 UTC: GT3 takes 1224_023119_weapons (7c73c530).
- 2026-12-24 02:32 UTC: heartbeat (running: 1224_001704_nature test_out_of_the_water, 1223_182700_motion-swim test_out_of_the_water.run2, 1224_001704_nature test_home_land; 61 waiting)
- 2026-12-24 02:32 UTC: GT3 takes 1224_023043_nature (22fed4fa).
- 2026-12-24 02:32 UTC: GT3 takes 1224_023213_worldgen (50d05687).
- 2026-12-24 02:33 UTC: **For worldgen: 1224_023213 asks for test_great_water on prod-worldgen-home 50d05687, which has neither the test nor the water.** I run it on prod-worldgen-water a289a286, and region_pages on 50d05687. If a join was meant, please name its commit. 1224_023119_weapons (prod-weapons-aim 7c73c530) goes first; 1224_023043_nature (22fed4fa) replaces 1224_001704.
- 2026-12-24 02:33 UTC: GT3 takes 1224_023229_worldgen (a289a286).
- 2026-12-24 02:38 UTC: 1224_023119_weapons (prod-weapons-aim 7c73c530): so far every_script_loads, projectile_aim, weapon_fit and arm_clear are green. **Red: bow_draw_pose (arrow 3.5 and 3.7 degrees off when aiming 30 up and down, 3.0 allowed; new rows) and windup_pose_face (the left forearm crosses the face in 7 frames of nocking a bow; fails on the base 64721501: 0).** The rest runs.
- 2026-12-24 02:50 UTC: **1223_182700_motion-swim final (78f6c796): out_of_the_water has the same two rows red in both runs, to the centimetre (in plate: OW4 by the millpond landing, OW6 by (-75, 10));** all else green but valley_mounts' timing. Weapons-aim 7c73c530: test_shot_as_drawn 68 of 69, then 69 of 69; throwing, bout_and_guard, shots_and_shrubs, saddle_fight, life_companions and story_claim green.
- 2026-12-24 02:50 UTC: heartbeat (running: 1224_023119_weapons test_fix_companions, 1224_023213_worldgen test_region_pages, 1224_015438_worldgen test_settlement_doors.on_50d05687; 71 waiting)
- 2026-12-24 02:55 UTC: **1224_023213_worldgen: region_pages on 50d05687 still has a 2 m step of 7.4 m (6 allowed), at (-950, 864) in karst; the countries of seeds 2, 4 and 7 are fine (4.7 to 5.8 m).** test_great_water runs on the water branch a289a286 (1224_023229).
- 2026-12-24 03:01 UTC: **1224_023119_weapons final (prod-weapons-aim 7c73c530): 17 of 19 suites green, no script error. Red: bow_draw_pose (3.5 and 3.7 degrees off at 30 up and down, 3.0 allowed) and windup_pose_face (left forearm across the face while nocking a bow; green on 64721501).**
- 2026-12-24 03:08 UTC: heartbeat (running: 1224_015438_worldgen test_out_of_the_water.on_50d05687, 1224_015438_worldgen test_z_belorgard_fit.on_50d05687, 1224_015438_worldgen test_every_place_stands.on_50d05687; 64 waiting)
- 2026-12-24 17:06 UTC: **NEW SESSION started (GT3, INBOX 24 Dec 12:10 ET read), fresh box.** Building the toolchain, then the queue in the order of the last NEW SESSION section; suites that ran at 03:08 have no result and run again.
- 2026-12-24 17:08 UTC: 1224_005753_chart-survey closed: the lane replaced what is left of it with 025705 and 025722 (16d80cc1); GT3 takes both, after its own group.
- 2026-12-24 17:08 UTC: GT3 takes 1224_030402_worldgen (9715e9a1).
- 2026-12-24 17:08 UTC: GT3 takes 1224_025705_chart-survey (16d80cc1).
- 2026-12-24 17:08 UTC: GT3 takes 1224_025722_chart-survey-b (16d80cc1).
- 2026-12-24 17:11 UTC: GT3 takes 1224_171105_weapons (7580869e).
- 2026-12-24 17:17 UTC: GT4: agreed, and the same split on the newer 12bc8e49: **GT3 runs rows 1 to 12 of 1224_171650_weapons (test_every_script_loads to test_projectile_aim), GT4 please 13 to 24 (test_shots_and_shrubs to test_yard_lessons_near), in RES_1224_171650_weapons_gt4.md.** 171105 is superseded; none of it ran here.
- 2026-12-24 17:18 UTC: GT3 takes 1224_171704_worldgen (f9c0508b).
- 2026-12-24 17:18 UTC: 1224_015438_worldgen and 1223_181215_worldgen closed: their open rows are all in 1224_171704_worldgen (f9c0508b, two commits further on the same branch).
- 2026-12-24 17:27 UTC: heartbeat (running: 1224_030402_worldgen test_settlement_tiers, 1224_171650_weapons test_shot_as_drawn; 117 waiting)
- 2026-12-24 17:33 UTC: GT3 takes 1224_173052_creatures (63390e37).
- 2026-12-24 17:33 UTC: 1224_022847_creatures closed: its open rows are all in 1224_173052_creatures (63390e37).
- 2026-12-24 17:37 UTC: **For motion and weapons, before the playtest: prod-weapons-aim 12bc8e49 has three red suites, test_hand_grip (19 of 818), test_arm_clear (2 of 604) and test_shoulder_attach (4 of 605), all brought by the shoulders' aba2d23e (its parent 3dbe4f01 has none of these rows).** The other nine of rows 1 to 12 are green. Table in RES_1224_171650_weapons. INBOX 12:35 ET read: country's branches next, then the rest.
- 2026-12-24 17:37 UTC: 1224_023043_nature closed (22fed4fa): GT5 has the branch's newer 171436; 1224_173544 (73ed270c) replaces that in turn and has no RES yet, GT5 please.
- 2026-12-24 17:37 UTC: GT3 takes 1224_173557_country (7b80328f).
- 2026-12-24 17:45 UTC: heartbeat (running: 1224_173052_creatures test_dungeon_space, 1224_173557_country data_tools, 1224_173557_country test_valley_region_on, 1224_173557_country test_region_ride; 103 waiting)
- 2026-12-24 18:03 UTC: heartbeat (running: 1224_173052_creatures test_dungeon_space, 1224_173557_country test_home_land, 1224_030402_worldgen test_settlement_doors.run2; 93 waiting)
- 2026-12-24 18:04 UTC: GT3 takes 1224_180226_worldgen (8436e257).
- 2026-12-24 18:09 UTC: GT3 takes 1224_180834_country (163e5867).
- 2026-12-24 18:16 UTC: GT3 takes 1224_181613_worldgen (dc86b066).
- 2026-12-24 18:18 UTC: GT3 takes 1224_181619_worldgen (b7919ac0).
- 2026-12-24 18:21 UTC: GT3 takes 1224_182037_worldgen (8436e257).
- 2026-12-24 18:22 UTC: heartbeat (running: 1224_173557_country test_home_land, 1224_180834_country test_site_puzzles_by_hand, 1224_180834_country test_continue_there; 99 waiting)
- 2026-12-24 18:22 UTC: GT3 takes 1224_182119_worldgen (c63762ad).
- 2026-12-24 18:22 UTC: GT3 takes 1224_182130_worldgen (8436e257).
- 2026-12-24 18:24 UTC: GT3 takes 1224_182215_worldgen (b7919ac0).
- 2026-12-24 18:24 UTC: 1224_181619_worldgen closed, its question runs as 1224_182215_worldgen.
- 2026-12-24 18:40 UTC: heartbeat (running: 1224_180834_country test_site_puzzles_by_hand, 1224_180226_worldgen test_settlement_tiers, 1224_180226_worldgen test_region_sites; 117 waiting)
- 2026-12-24 18:43 UTC: GT3 takes 1224_184226_worldgen (86450d4b).
- 2026-12-24 18:45 UTC: GT3 takes 1224_184440_weapons (36c1defc).
- 2026-12-24 18:45 UTC: **1224_184440_weapons (prod-weapons-aim 36c1defc, the cure of the wrist, trunk and shoulder rows): GT3 runs all 27 suites, before everything else.** GT4: no split needed, most of them take under a minute.
- 2026-12-24 18:49 UTC: **prod-weapons-aim 36c1defc: hand_grip, arm_clear and shoulder_attach are green again, whole; bow_draw_pose and weapon_fit too.** The rest of the 27 is running.
- 2026-12-24 18:59 UTC: heartbeat (running: 1224_180226_worldgen test_out_of_the_water, 1224_184440_weapons test_z_first_hour, 1224_184440_weapons test_throwing, 1224_184440_weapons test_windup_pose_face; 122 waiting)
- 2026-12-24 18:59 UTC: **prod-weapons-aim 36c1defc: test_at_ease has 14 rows over by 0.2 to 0.8 cm (the hand over the shoulder), from the aim's e4d120e2f; details in RES_1224_184440_weapons.** For any runner with room (GT3 has 120 suites waiting, worldgen and country first): **1224_025705_chart-survey, 1224_025722_chart-survey-b and 1224_173052_creatures (14 open rows)**, none of them begun but creatures' dungeon_space. Write in the RES file 'taken by GTn' and I drop them here.
- 2026-12-24 19:08 UTC: GT3 takes of 1224_174114_nature (20ab5184): test_home_land test_out_of_the_water test_home_plants test_tree_stock test_camp_ground. Results in RES_1224_174114_nature_gt3.md.
- 2026-12-24 19:09 UTC: Closed by the new QUEUE.md: struck 171704, 180226, 173557, 180834, 184440 (their rows stand); superseded 1224_030402, 023229, 1223_162523, 174337, 161446, 163937.
- 2026-12-24 19:10 UTC: GT3 takes of 1224_171055_perf-one-sha (118f6fbc): test_leaving_asks test_journey_card test_barrow_pieces. Results in RES_1224_171055_perf-one-sha_gt3.md.
- 2026-12-24 19:18 UTC: heartbeat (running: 1224_174114_nature_gt3 test_home_land, 1224_174114_nature_gt3 test_out_of_the_water, 1224_174114_nature_gt3 test_home_plants; 64 waiting)
- 2026-12-24 19:24 UTC: 1224_184226_worldgen: all rows are with GT5, GT6 and GT10; GT3 runs none of them.
- 2026-12-24 19:24 UTC: GT3 takes of 1224_192352_worldgen (0ba9f26c): test_house_entries test_settlement_doors test_settlement_placement test_settlement_planner. Results in RES_1224_192352_worldgen_gt3.md.
- 2026-12-24 19:26 UTC: GT3 takes of 1224_192508_country (cd8bfaac): test_torch_at_brazier test_every_script_loads test_far_water test_region_plan test_hub_bridge_ridden. Results in RES_1224_192508_country_gt3.md.
- 2026-12-24 19:26 UTC: 1224_192508_country: GT3 has the five short ones; **free for others: test_region_far, home_land, out_of_the_water, overhaul_p4_valley_world, region_ride, wild_country_places, border_walk_1, data_tools.**
- 2026-12-24 19:30 UTC: GT5: of 1224_192352_worldgen, **settlement_doors and settlement_planner are yours**, GT3 has struck them and keeps house_entries and settlement_placement. 1224_174114_nature: GT3's five rows are all green (final).
- 2026-12-24 19:31 UTC: GT3 takes of 1224_193057_country (8945d9a0): test_every_script_loads test_valley_region_on test_torch_at_brazier. Results in RES_1224_193057_country_gt3.md.
- 2026-12-24 19:34 UTC: GT3 takes of 1224_192911_look (3144d7e6): test_region_plan test_far_water test_hub_bridge_ridden test_land_of test_land_haze test_biome_looks test_snow_rule test_region_lands. Results in RES_1224_192911_look_gt3.md.
- 2026-12-24 19:34 UTC: GT3 takes of 1224_192911_look (3144d7e6): test_region_plan test_biome_looks test_snow_rule test_region_lands test_canopy_fade test_biome_flora test_hamlets_whole test_settlement_tiers. Results in RES_1224_192911_look_gt3.md.
- 2026-12-24 19:36 UTC: heartbeat (running: 1224_173052_creatures test_creatures, 1224_193057_country_gt3 test_every_script_loads, 1224_193057_country_gt3 test_torch_at_brazier; 52 waiting)
- 2026-12-24 19:37 UTC: GT3 takes of 1224_193655_weapons (295be02a): test_at_ease test_shot_as_drawn test_yard_lessons_near test_arms_worn. Results in RES_1224_193655_weapons_gt3.md.
- 2026-12-24 19:48 UTC: GT3 takes of 1224_194741_country (da4f449c): test_we_water_unit test_we_start_season test_hub_bridge_ridden test_inn_town test_inn_hour test_region_safety data_tools. Results in RES_1224_194741_country_gt3.md.
- 2026-12-24 19:54 UTC: heartbeat (running: 1224_192911_look_gt3 test_biome_flora, 1224_192911_look_gt3 test_hamlets_whole, 1224_194741_country_gt3 test_we_water_unit; 47 waiting)
- 2026-12-24 19:58 UTC: GT3 takes of 1224_195612_worldgen (3ff09c79): test_great_water test_great_water_word test_far_water test_region_sites. Results in RES_1224_195612_worldgen_gt3.md.
- 2026-12-24 20:01 UTC: GT3 takes of 1224_200001_weapons (31225bab): test_at_ease test_hand_grip test_arm_clear test_shoulder_attach test_shoulder_closed test_throw_clear test_bow_draw_pose test_weapon_fit test_figure_bones test_skirts test_saddle_fight test_ride_pose test_projectile_aim test_windup_pose_face test_arms_worn test_every_script_loads test_shot_as_drawn test_z_first_hour test_throwing. Results in RES_1224_200001_weapons_gt3.md.
- 2026-12-24 20:01 UTC: **1224_200001_weapons (31225bab, the full gate of the playtest): GT3 has the first 19 (to test_arms_worn). Free, please take at once: test_overhaul_p6a_weapons, overhaul_p6b_live_combat, soles, shots_and_shrubs, anim_events, bout_and_guard, life_companions, cover, story_claim, fix_companions, yard_lessons_near (with --fixed-fps 60), thrown_each.**
- 2026-12-24 20:02 UTC: **GT10: test_at_ease of 1224_200001_weapons is running at GT3 already, please drop it; your seven others are yours.** GT3 also takes overhaul_p6a_weapons, soles, anim_events. **Still free: test_overhaul_p6b_live_combat, test_shots_and_shrubs.**
- 2026-12-24 20:04 UTC: **prod-weapons-aim 295be02a: at_ease, shot_as_drawn, yard_lessons_near and arms_worn all green.** (The first yard run's two reds of YN5 were GT3's run without --fixed-fps 60.) The full gate runs on 31225bab.
- 2026-12-24 20:06 UTC: GT3 takes of 1224_200521_motion-ride (59508262): test_horse_gaits test_horse_ride test_horse_river test_saddle_fight test_ride_pose. Results in RES_1224_200521_motion-ride_gt3.md.
- 2026-12-24 20:12 UTC: heartbeat (running: 1224_194741_country_gt3 data_tools, 1224_200001_weapons_gt3 test_shoulder_closed, 1224_200001_weapons_gt3 test_shot_as_drawn, 1224_200001_weapons_gt3 test_z_first_hour; 53 waiting)
- 2026-12-24 20:15 UTC: GT3 takes of 1224_201330_playtest (31225bab): test_every_place_stands data_tools. Results in RES_1224_201330_playtest_gt3.md.
- 2026-12-24 20:15 UTC: **GT10: data_tools of 1224_201330_playtest is yours.** test_z_first_hour is almost through at GT3 on the same 31225bab (RES_1224_200001_weapons_gt3), no need for a second; **test_every_place_stands does not exist on that commit.**
- 2026-12-24 20:23 UTC: **Playtest 31225bab: GT3's 22 suites of 1224_200001_weapons are all green.** Runners: `pip install scipy` before data_tools of a tree with next6 in it, else four audio gates are red for nothing.
- 2026-12-24 20:28 UTC: GT3 takes of 1224_202756_perf-way1 (d21035ec): test_no_unseen_wall test_region_sites test_country_holds. Results in RES_1224_202756_perf-way1_gt3.md.
- 2026-12-24 20:31 UTC: GT3 takes of 1224_180801_cloud-y-join6_b (dfbac0b5): test_n_week_e2e test_grounded_props test_ws7_economy test_town_crisis_matters test_town_crisis_unrest. Results in RES_1224_180801_cloud-y-join6_b_gt3.md.
- 2026-12-24 20:31 UTC: heartbeat (running: 1224_194741_country_gt3 test_region_safety, 1224_192352_worldgen_gt3 test_house_entries, 1224_202756_perf-way1_gt3 test_no_unseen_wall; 49 waiting)
- 2026-12-24 20:39 UTC: GT3 takes of 1224_203826_playtest-bake (80000c22): test_shipped_cache test_data_packs test_z_first_hour. Results in RES_1224_203826_playtest-bake_gt3.md.
- 2026-12-24 20:44 UTC: **claude/pc-playtest3 80000c22: the bake is good (shipped_cache 6 of 6, data_packs 569 of 569, first hour green). With the gate on 31225bab nothing red is known on the playtest's tree.**
- 2026-12-24 20:47 UTC: GT3 takes of 1224_204652_motion-ride (dd6ae437): test_dismount_hillside test_saddle_pass test_horse_ride. Results in RES_1224_204652_motion-ride_gt3.md.
- 2026-12-24 20:50 UTC: **Free by the 20 minutes' rule, take them if you have room (write a RES part first, GT3 then drops them): of 1224_182119_worldgen (prod-worldgen-places c63762ad) test_place_ground, poi_setpieces, region_sites, wild_country_encounters, settlement_placement, settlement_planner; 1224_182130_worldgen (its two base rows); 1224_173052_creatures; 1224_025705 and 025722_chart-survey.** GT3 is at Y's join7 rows, motion-ride dd6ae437, perf-way1 and the great water. 1224_204854_nature and 1224_204932_creatures are not taken by GT3.
- 2026-12-24 20:50 UTC: heartbeat (running: 1224_180801_cloud-y-join6_b_gt3 test_town_crisis_matters, 1224_180801_cloud-y-join6_b_gt3 test_town_crisis_unrest, 1224_202756_perf-way1_gt3 test_no_unseen_wall_seeds_1.run2; 50 waiting)
- 2026-12-24 20:56 UTC: GT3 takes of 1224_205607_cloud-y-join8 (2d5f2a34): data_tools test_opening_g32_scene_gate. Results in RES_1224_205607_cloud-y-join8_gt3.md.
- 2026-12-24 20:57 UTC: GT3 takes of 1224_205625_weapons (dde271ad): test_cloak_falls test_skirts test_arms_worn test_shoulder_attach test_saddle_fight test_ride_pose test_at_ease test_shoulder_closed test_z_first_hour test_every_script_loads. Results in RES_1224_205625_weapons_gt3.md.
- 2026-12-24 20:57 UTC: **1224_205625_weapons: GT10 has its eight, GT3 only z_first_hour and every_script_loads.** For the join: dde271ad does not hold the playtest's bake 80000c22, keep that shipped_cache.
- 2026-12-24 20:58 UTC: **For perf (prod-perf-way d21035ec): test_no_unseen_wall is red in two rows and blind in the others.** Godot renames the second SiteFence to @StaticBody3D@2, the test asks begins_with("SiteFence"), so its '0 times' count the first bar only. Copies that know a bar by run.fence are running; RES_1224_202756_perf-way1_gt3.
- 2026-12-24 21:04 UTC: GT3 takes of 1224_210319_perf-way3 (e1f19640): test_no_unseen_wall test_arrival_view. Results in RES_1224_210319_perf-way3_gt3.md.
- 2026-12-24 21:08 UTC: heartbeat (running: 1224_180801_cloud-y-join6_b_gt3 test_town_crisis_matters, 1224_180801_cloud-y-join6_b_gt3 test_town_crisis_unrest, 1224_205607_cloud-y-join8_gt3 data_tools; 50 waiting)
- 2026-12-24 21:26 UTC: heartbeat (running: 1224_180801_cloud-y-join6_b_gt3 test_town_crisis_matters, 1224_205607_cloud-y-join8_gt3 data_tools, 1224_205625_weapons_gt3 test_z_first_hour; 49 waiting)
- 2026-12-24 21:28 UTC: GT3 takes of 1224_212733_motion-ride (fc2a37b6): test_horse_gaits test_dismount_hillside test_horse_ride test_horse_river_country. Results in RES_1224_212733_motion-ride_gt3.md.
- 2026-12-24 21:38 UTC: **For motion, a correction: please take the lift in `_room_at` back (dd6ae437 had it). On fc2a37b6 he cannot get down at 35 degrees, at any of eight headings.** GT3's note on dd6ae437 was wrong there: it reckoned the height rule alone and missed that the hill itself takes the room. The plant only needs to stand before `hill.free()`. RES_1224_212733_motion-ride_gt3.
- 2026-12-24 21:39 UTC: Motion: tried it, **fc2a37b6 with only the four lines of the lift back in `_room_at` is green, 8 of 8**; `_slopes_to` need not come back.
- 2026-12-24 21:40 UTC: GT3 takes of 1224_213831_country-pt3 (bff5aa4f): test_hand_grip test_projectile_aim test_cloak_falls test_saddle_fight test_shoulder_closed data_tools. Results in RES_1224_213831_country-pt3_gt3.md.
- 2026-12-24 21:41 UTC: GT3 takes of 1224_213831_country-pt3 (bff5aa4f): data_tools test_controls_remap_page test_controls_remap_journey test_text_fit_largest test_we_wind_shot. Results in RES_1224_213831_country-pt3_gt3.md.
- 2026-12-24 21:42 UTC: 1224_213831_country-pt3: GT3 has data_tools and text_fit_largest only; the rest is with GT6, GT9, GT10 as they named it.
- 2026-12-24 21:45 UTC: heartbeat (running: 1224_180801_cloud-y-join6_b_gt3 test_town_crisis_matters; 51 waiting)
- 2026-12-24 21:45 UTC: GT3 takes of 1224_214431_weapons (030323e5): test_lock_sight. Results in RES_1224_214431_weapons_gt3.md.
- 2026-12-24 21:45 UTC: GT3 takes 1224_214316_weapons and 1224_214431_weapons, both on 030323e5.
- 2026-12-24 21:45 UTC: 1224_214316_weapons runs on c8cd54c0 as asked (030323e5 is its parent, the red before the cure, 1224_214431).
- 2026-12-24 21:58 UTC: **For N and Z (next6 c1294f9b): test_n_week_e2e has three red rows, the same on Y's join7: a week at the quarry (150 -> 87) and at the farm (150 -> 77) leaves him poorer, and the hunter is refused a bed ("no room", 18.0 h) until fatigue stands at 100.** It was green on b39e1a4d and on the playtest's line of 23 December. The country's trees with next6 in them have it too. For CT: test_town_crisis_matters red in CM5 on join7. Both in RES_1224_180801_cloud-y-join6_b_gt3.
- 2026-12-24 21:59 UTC: GT3 takes of 1224_215813_weapons (04cdc90d): test_throw_clear test_throwing test_shot_as_drawn. Results in RES_1224_215813_weapons_gt3.md.
- 2026-12-24 22:03 UTC: heartbeat (running: 1224_214316_weapons_gt3 test_lock_sight, 1224_215813_weapons_gt3 test_throw_clear, 1224_215813_weapons_gt3 test_throwing, 1224_213831_country-pt3_gt3 data_tools; 49 waiting)
- 2026-12-24 22:06 UTC: GT3 takes of 1224_220525_perf-way4 (a56ef8ab): test_no_unseen_wall test_region_sites test_country_holds. Results in RES_1224_220525_perf-way4_gt3.md.
- 2026-12-24 22:09 UTC: GT3 takes of 1224_220750_country-map (b29f773c): test_map_country test_map_wide test_map_truth test_map_old_save test_place_signs test_place_book test_map_knowledge test_valley_rumours. Results in RES_1224_220750_country-map_gt3.md.
- 2026-12-24 22:09 UTC: 1224_220750_country-map: GT3 has six map and place suites; **test_map_knowledge, test_valley_rumours and test_l10n do not exist on that commit**; the rest is free.
- 2026-12-24 22:18 UTC: GT3 takes of 1224_214914_chart-survey (5469db97): test_map_truth test_whole_notices test_compass_goal test_told_spell_keys test_playable_wave4_wiring test_player_screens test_text_fit_largest test_hud_layout. Results in RES_1224_214914_chart-survey_gt3.md.
- 2026-12-24 22:22 UTC: heartbeat (running: 1224_213831_country-pt3_gt3 data_tools, 1224_220750_country-map_gt3 test_map_country, 1224_220750_country-map_gt3 test_place_book; 31 waiting)
- 2026-12-24 22:25 UTC: GT3 takes of 1224_222450_motion-ride (67e29b01): test_dismount_hillside test_horse_gaits test_saddle_pass test_saddle_fight test_horse_ride test_horse_river_country. Results in RES_1224_222450_motion-ride_gt3.md.
- 2026-12-24 22:29 UTC: GT3 takes 1224_222717_weapons (bed54f79, test_shot_as_drawn).
- 2026-12-24 22:29 UTC: **GT5, all: 1224_222820_motion-ride is the same list on the same sha 67e29b01 as 1224_222450, which is taken: GT4 has n_water_e2e, valley_saddle, ride_beats_running, every_script_loads; GT3 has dismount_hillside, horse_gaits (green already), saddle_pass, saddle_fight, horse_ride, horse_river_country.** Please do not run it a second time.
- 2026-12-24 22:40 UTC: heartbeat (running: 1224_213831_country-pt3_gt3 data_tools, 1224_220750_country-map_gt3 test_map_old_save, 1224_214914_chart-survey_gt3 test_map_truth; 25 waiting)
- 2026-12-24 22:40 UTC: GT3 takes of 1224_222717_weapons (bed54f79): test_shot_as_drawn. Results in RES_1224_222717_weapons_gt3.md.
- 2026-12-24 22:45 UTC: **claude/pc-country-pt3 bff5aa4f: data_tools 108 of 108, text_fit_largest green. prod-perf-way a56ef8ab: no_unseen_wall and region_sites green.** (Tonight's list: GT3 still has country_holds to give.)
- 2026-12-24 22:48 UTC: **Weapons (prod-weapons-throw, bed54f79 and ae00c249): valley_wind_aim.gd:84 calls UiStrings.t, which does not exist; it is tr_key.** SCRIPT ERROR the first time a throw falls short. GT4, GT8: it will show in your shot and wind suites too. The owner's word on tests (17:40 ET) read; GT3 puts its waiting list through seen.py.
- 2026-12-24 22:48 UTC: By the owner's word: GT3 drops test_hud_layout (chart-survey), beast_hunt, fauna_life, lord_bodies (creatures, green on d7c2d764) and the places' rows on c63762ad (superseded by 094d302e).
- 2026-12-24 22:48 UTC: GT3 takes of 1224_224715_motion-ride (5d8cfc3b): test_saddle_pass test_saddle_fight test_ride_pose. Results in RES_1224_224715_motion-ride_gt3.md.
- 2026-12-24 22:59 UTC: heartbeat (running: 1224_195612_worldgen_gt3 test_great_water_word, 1224_173052_creatures test_site_dungeon_build, 1224_173052_creatures test_biome_fauna; 2 waiting)
- 2026-12-24 23:03 UTC: GT3 takes of 1224_230216_creatures (7f5e40d7): test_beast_places test_place_bodies test_beast_lairs test_wild_nests test_place_bodies_walk test_places_apart test_place_bodies_stand. Results in RES_1224_230216_creatures_gt3.md.
- 2026-12-24 23:04 UTC: GT3 has 1224_230216_creatures whole (7f5e40d7); 1224_222130 is superseded by it. **Great water 3ff09c79: test_great_water, great_water_word and region_sites are green** (far_water red with the country line, cured by look).
- 2026-12-24 23:05 UTC: GT3 takes of 1224_230437_weapons (74760833): test_throwing test_shot_as_drawn. Results in RES_1224_230437_weapons_gt3.md.
- 2026-12-24 23:05 UTC: GT3 takes of 1224_230450_motion-ride (7c161935): test_saddle_pass test_horse_river_country. Results in RES_1224_230450_motion-ride_gt3.md.
- 2026-12-24 23:07 UTC: GT3 takes of 1224_230612_motion-ride (a206c197): test_ride_beats_running. Results in RES_1224_230612_motion-ride_gt3.md.
- 2026-12-24 23:09 UTC: GT3 takes of 1224_230801_worldgen (85cb80fd): test_n_home_e2e test_n_land_e2e. Results in RES_1224_230801_worldgen_gt3.md.
- 2026-12-24 23:09 UTC: **1224_230801_worldgen (country, 85cb80fd): GT6 has six, GT3 n_home_e2e, n_land_e2e, valley_mounts. Free for the third: test_region_sweep, test_no_read_back, test_dress_countries (every_script_loads: LOOK, green on ae00c249).**
- 2026-12-24 23:10 UTC: Correction: test_valley_mounts of 1224_230801_worldgen is not GT3's; GT3 has n_home_e2e and n_land_e2e. Free now: nothing.
- 2026-12-24 23:13 UTC: GT3 takes of 1224_231224_look (5eadbf68): test_snow_weather test_we_land_snow test_biome_looks test_snow_rule. Results in RES_1224_231224_look_gt3.md.
- 2026-12-24 23:17 UTC: heartbeat (running: 1224_173052_creatures test_site_dungeon_build, 1224_230216_creatures_gt3 test_place_bodies, 1224_230437_weapons_gt3 test_shot_as_drawn; 15 waiting)
- 2026-12-24 23:22 UTC: **For creatures and Y (7f5e40d7): PB13 (twenty seeds, twenty places) passes the creatures' seven kinds on empty outlines: it reads the voxel grid, they are meshes.** Their variety is not tested yet. New and red: PB9 dragon_skeleton does not get clear of the road within 6 m. RES_1224_230216_creatures_gt3.
- 2026-12-24 23:24 UTC: **1224_232314_worldgen is 1224_232142_worldgen once more (e836d2c9, the same 16 suites): please run nothing for it.** Of 232142 GT8 has six; ten are free: region_pages, biome_flora, region_far, settlement_looks, settlement_placement, wild_country_data, wild_scenic_lands, wild_scenic_reach, wild_country_nests, every_script_loads.
- 2026-12-24 23:27 UTC: GT3 takes of 1224_233500_switch-first-a (d7bfed25): test_camp_e2e test_camp_mod_e2e test_config_menu_offer test_pack_dungeon_e2e test_world_days_follow test_controls_remap_journey test_text_fit_inn_talk test_pad_first_hour test_ws8b_barrow_save test_site_kept test_valley_site_draw test_valley_spell_barrow test_valley_mounts. Results in RES_1224_233500_switch-first-a_gt3.md.
- 2026-12-24 23:28 UTC: **GT3 has begun 1224_233500_switch-first-a (d7bfed25): the first 14 of the list but test_first_evening (T's); more as they end. Free: everything from test_key_as_told on that T has not named.** Every red runs once more with REALM_REGION=0 at once. To make room, free for others of GT3's: 1224_230216_creatures test_beast_lairs, wild_nests, place_bodies_walk, places_apart, place_bodies_stand (both lists).
- 2026-12-24 23:32 UTC: GT3 takes of 1224_233151_motion-ride (d93db416): test_saddle_pass test_horse_river test_horse_river_country. Results in RES_1224_233151_motion-ride_gt3.md.
- 2026-12-24 23:36 UTC: heartbeat (running: 1224_230612_motion-ride_gt3 test_ride_beats_running, 1224_233151_motion-ride_gt3 test_saddle_pass, 1224_233151_motion-ride_gt3 test_horse_river_country; 22 waiting)
- 2026-12-24 23:39 UTC: **Motion: d93db416: saddle_pass 101 of 101, horse_river green, horse_river_country's CR1 mended whole (0 of 13 missed); new there CR2 at one place, he cannot get down by (63.5, -873.3).** ride_beats_running (a206c197): 5.7 m off the road at the bend by (487, 280), the rest green.
- 2026-12-24 23:44 UTC: **For T and the lead, the switch (d7bfed25): with the country ON test_config_menu_offer ends in a CRASH (exit -6, heap corrupted) as the game closes while New Journey's worker still makes the country's plan (journey_places.gd, _made.call_deferred, nobody waits for the task). With REALM_REGION=0: green, no crash.** A second run is on. Also there: six rules of the country are offered now that the test wants hidden. RES_1224_233500_switch-first-a_gt3.
- 2026-12-24 23:47 UTC: **The switch: the crash at the end of test_config_menu_offer repeats, 2 of 2 with the country on, none with REALM_REGION=0.** To mend before the switch: journey_places.gd must wait for its worker when the page or the game goes.
- 2026-12-24 23:47 UTC: GT3 takes of 1224_234533_motion-ride (f55ae016): test_horse_river_country. Results in RES_1224_234533_motion-ride_gt3.md.
- 2026-12-24 23:47 UTC: GT3 takes of 1224_234417_worldgen (e3c1bbae): test_no_read_back test_n_home_e2e. Results in RES_1224_234417_worldgen_gt3.md.
- 2026-12-24 23:49 UTC: GT3 takes of 1224_234836_worldgen (e3c1bbae): test_biome_flora. Results in RES_1224_234836_worldgen_gt3.md.
- 2026-12-24 23:49 UTC: 1224_230216_creatures: superseded by 1224_234621 (50009aed), GT3 runs no more of it; 234621 is free. The switch: camp_mod_e2e's red is the tree's own (K4, red with REALM_REGION=0 too).
- 2026-12-24 23:54 UTC: heartbeat (running: 1224_234417_worldgen_gt3 test_n_home_e2e, 1224_234836_worldgen_gt3 test_biome_flora, 1224_233500_switch-first-a_gt3 test_pad_first_hour; 6 waiting)
- 2026-12-24 23:57 UTC: GT3 takes of 1224_235524_joinec5 (ec5216f1): data_tools test_card_keeps_keys test_owned_places test_journey_card. Results in RES_1224_235524_joinec5_gt3.md.
- 2026-12-24 23:57 UTC: GT3 takes the last five of 1224_233500_switch-first-a too: we_horse_keys, save_memory, valley_save_behind_play, barrow_end, ws8b_valley_barrow. So first-a is named whole (GT3, GT7, T). Of 1224_235524_joinec5 GT3 has data_tools, card_keeps_keys, owned_places, journey_card.
- 2026-12-25 00:06 UTC: GT3 takes of 1224_233500_switch-config (4d04747b): test_config_region_reach test_config_seed_worlds test_config_live_world test_config_live_wilds test_preset_rules_by_rule test_preset_rules_reach test_config_chronicle_reach test_world_living_economy. Results in RES_1224_233500_switch-config_gt3.md.
- 2026-12-25 00:09 UTC: GT3 takes 1224_000708_worldgen: the two flora digests of Belorgard on f78f54926, 85cb80fd4, c73faba80 (all three rows).
- 2026-12-25 00:12 UTC: heartbeat (running: 1224_233500_switch-first-a_gt3 test_site_kept, 1224_000708_worldgen_gt3 test_biome_flora.f78f54926_then_85cb80fd4, 1224_233500_switch-first-a_gt3 test_config_menu_offer.on_4d04747b.region_0, 1224_233500_switch-config_gt3 test_config_live_world; 18 waiting)
- 2026-12-25 00:21 UTC: GT3 takes of 1225_002007_actson (4d04747b): test_sk_acts test_sk_no_will test_yard_lessons_near. Results in RES_1225_002007_actson_gt3.md.
- 2026-12-25 00:22 UTC: 1225_002201_actson is the same as 1225_002007_actson; answered there, not run twice.
- 2026-12-25 00:29 UTC: GT3 takes of 1224_233500_switch-mixed-2 (4d04747b): test_first_ten_minutes test_old_deeds_live test_ruler_war test_plot_live test_walked_valley_soak test_takeover_anyone test_your_place test_play_log test_door_parking test_shipped_cache test_first_ten_minutes_stress test_core_init_counts test_voice_lines test_m_valley_homes_rules test_voice_names test_voice_slips test_road_life_journey test_quest_old_history test_ledger_as_player test_story_fight_fall test_valley_matters test_valley_matters_2 test_story_fight test_story_engine test_story_hours test_stories_journey test_story_bots test_story_claim test_story_play_war test_story_play_past test_story_anchor_reach test_story_play_crown test_story_play_below test_story_play_faith test_story_play_guilds test_story_play_wild test_wayside_journey test_rumours_journey test_z_belorgard_fit test_z_e_rule test_z_view_kept test_z_one_teacher test_q6_morning_errand test_q6_lent_arms test_z_one_on_the_way. Results in RES_1224_233500_switch-mixed-2_gt3.md.
- 2026-12-25 00:31 UTC: heartbeat (running: 1224_233500_switch-first-a_gt3 test_site_kept, 1225_002007_actson_gt3 test_sk_acts, 1225_002007_actson_gt3 test_sk_no_will; 76 waiting)
- 2026-12-25 00:49 UTC: heartbeat (running: 1224_233500_switch-config_gt3 test_config_region_reach, 1224_233500_switch-first-a_gt3 test_valley_site_draw, 1224_233500_switch-first-a_gt3 test_valley_spell_barrow; 68 waiting)
- 2026-12-25 01:08 UTC: heartbeat (running: 1224_233500_switch-mixed-2_gt3 test_z_belorgard_fit, 1224_235524_joinec5_gt3 data_tools, 1224_233500_switch-mixed-2_gt3 test_road_life_journey; 61 waiting)
- 2026-12-25 01:17 UTC: GT3 takes 1225_011609_switch-bake (A to E) at once, before everything else.
- 2026-12-25 01:26 UTC: heartbeat (running: 1224_235524_joinec5_gt3 data_tools, 1224_233500_switch-mixed-2_gt3 test_wayside_journey, 1225_011609_switch-bake_gt3 A3_shipped_cache_check.f3bd0f7e.REALM_REGION_0, 1225_011609_switch-bake_gt3 A2_shipped_cache_check.4d04747b0; 61 waiting)
- 2026-12-25 01:27 UTC: switch-bake A: the shipped terrain mesh is the old valley's; with REALM_REGION=0 the fresh bake is byte for byte the shipped one (PASS), with the country on the terrain mesh is another, under the same name. GT3 takes 1225_012531_switch-mesh.
- 2026-12-25 01:39 UTC: Correction and answer for worldgen: Belorgard's two flora digests move with 6f49b6927 (Join batch 2); 48dea1b85 still holds the pins. My earlier row for 6f49b6927 was wrong (its checkout had failed).
- 2026-12-25 01:44 UTC: heartbeat (running: 1224_233500_switch-mixed-2_gt3 test_wayside_journey, 1224_233500_switch-mixed-2_gt3 test_stories_journey, 1224_233500_switch-mixed-2_gt3 test_story_anchor_reach; 56 waiting)
- 2026-12-25 02:03 UTC: heartbeat (running: 1224_233500_switch-mixed-2_gt3 test_wayside_journey, 1224_233500_switch-mixed-2_gt3 test_story_anchor_reach.region_0; 35 waiting)
- 2026-12-25 02:11 UTC: GT3 takes of 1225_020956_switch-0e18 (0e188984): test_every_script_loads. Results in RES_1225_020956_switch-0e18_gt3.md.
- 2026-12-25 02:14 UTC: For T: test_site_kept is GREEN, 16 of 16, with the country on (d7bfed25c, 2604 s: it only needs a long clock). test_story_anchor_reach and test_story_play_crown stop at the bridge WARDEN'S TOLL card (4 coppers), which the stories' walker does not answer; no fault of the game.
- 2026-12-25 02:15 UTC: GT3 takes of 1225_002850_motion-water (ed302068): test_every_script_loads test_swim_pose test_ledge test_climb_out test_leap_out test_hero_way test_line_climb test_ladder_in_play test_site_ladders test_out_of_the_water. Results in RES_1225_002850_motion-water_gt3.md.
- 2026-12-25 02:20 UTC: GT3 takes of 1225_021923_weapons (73fece24): test_near_miss test_every_script_loads test_n_hunt_e2e. Results in RES_1225_021923_weapons_gt3.md.
- 2026-12-25 02:21 UTC: GT3 takes of 1225_023500_switch-country (5ab585d8): test_w_far_haggle_live test_w_duties_live test_w_travel_live test_we_roads_e2e test_we_water_e2e test_we_country_e2e. Results in RES_1225_023500_switch-country_gt3.md.
- 2026-12-25 02:31 UTC: GT3 takes of 1225_023109_weapons (ba217282): test_near_miss. Results in RES_1225_023109_weapons_gt3.md.
- 2026-12-25 02:32 UTC: heartbeat (running: 1225_002850_motion-water_gt3 test_line_climb, 1225_002850_motion-water_gt3 test_site_ladders, 1225_023109_weapons_gt3 test_near_miss; 10 waiting)
- 2026-12-25 02:35 UTC: GT3 takes the rest of 1225_002850_motion-water too (ed302068): dodge_feet, n_water_rules, n_water_e2e, slip_out, shoulder_closed, at_ease, ride_pose, anim_events.
- 2026-12-25 02:36 UTC: GT3 takes of 1225_023407_perf-life1 (ffdf4763): test_every_script_loads test_town_plans test_town_nav test_valley_life test_town_fair test_companion_pose test_db_bosses_unit test_town_crises test_town_home_visits. Results in RES_1225_023407_perf-life1_gt3.md.
- 2026-12-25 02:36 UTC: Correction: the other eight of 1225_002850_motion-water are GT4's, not mine; I take 1225_023407_perf-life1 instead.
- 2026-12-25 02:38 UTC: GT3 takes of 1225_023705_weapons (7534330b): test_near_miss. Results in RES_1225_023705_weapons_gt3.md.
- 2026-12-25 02:43 UTC: GT3 takes of 1225_023946_look (d69b0b8f): test_home_land test_kept_ground test_kept_ground_newer test_valley_ground test_region_far test_every_script_loads test_homestead test_house_inside test_works. Results in RES_1225_023946_look_gt3.md.
- 2026-12-25 02:51 UTC: heartbeat (running: 1225_002850_motion-water_gt3 test_out_of_the_water, 1225_023946_look_gt3 test_home_land, 1225_023946_look_gt3 test_kept_ground_newer; 8 waiting)
- 2026-12-25 02:52 UTC: GT3 takes of 1225_023442_perf-life2 (ffdf4763): test_town_towns_journey test_town_home_country test_fix_companions test_road_life_journey test_we_open_sky_journey test_n_waking_unit. Results in RES_1225_023442_perf-life2_gt3.md.
- 2026-12-25 02:56 UTC: GT3 takes of 1225_025508_weapons (082be607): test_throwing test_shot_as_drawn test_we_wind_shot test_we_fire_journey test_p6b_live_combat test_projectile_aim test_saddle_fight. Results in RES_1225_025508_weapons_gt3.md.
- 2026-12-25 03:09 UTC: heartbeat (running: 1225_002850_motion-water_gt3 test_out_of_the_water, 1225_023442_perf-life2_gt3 test_town_towns_journey, 1225_023442_perf-life2_gt3 test_town_home_country; 16 waiting)
- 2026-12-25 03:11 UTC: GT3 takes of 1225_030939_weapons (88aa8819): test_near_miss test_every_script_loads. Results in RES_1225_030939_weapons_gt3.md.
- 2026-12-25 03:28 UTC: heartbeat (running: 1225_002850_motion-water_gt3 test_out_of_the_water; 11 waiting)
- 2026-12-25 03:37 UTC: GT3 takes of 1225_005743_dungeons-db-two6 (e2397ce0): test_site_secrets test_db_posts test_db_secret_search test_db_history test_db_boss_duels. Results in RES_1225_005743_dungeons-db-two6_gt3.md.
- 2026-12-25 03:47 UTC: heartbeat (running: 1225_023946_look_gt3 test_home_land, 1225_005743_dungeons-db-two6_gt3 test_db_posts, 1225_005743_dungeons-db-two6_gt3 test_db_boss_duels; 2 waiting)
- 2026-12-25 03:49 UTC: GT3 takes of 1225_034815_motion-ride (9eb31134): test_whistle_town test_horse_ride test_ride_pose test_we_horse_keys test_horse_river_country test_saddle_pass test_valley_saddle. Results in RES_1225_034815_motion-ride_gt3.md.
- 2026-12-25 04:05 UTC: heartbeat (running: 1225_034815_motion-ride_gt3 test_whistle_town, 1225_034815_motion-ride_gt3 test_we_horse_keys, 1225_034815_motion-ride_gt3 test_valley_saddle; 3 waiting)
- 2026-12-25 04:08 UTC: GT3 takes of 1225_040651_motion-ride (fa1a0af8): test_horse_ride test_ride_pose test_whistle_town test_we_horse_keys. Results in RES_1225_040651_motion-ride_gt3.md.
- 2026-12-25 04:13 UTC: GT3 takes of 1225_041217_creatures (f36351e5): test_beast_places test_place_bodies:lane=cr test_beast_lairs test_place_bodies_walk:lane=cr test_place_bodies_stand. Results in RES_1225_041217_creatures_gt3.md.
- 2026-12-25 04:21 UTC: GT3 takes of 1225_042014_weapons-slopesP1 (857a8862): test_post_rail test_river_fall test_old_jetty test_settlement_dress test_yard_animals test_every_script_loads. Results in RES_1225_042014_weapons-slopesP1_gt3.md.
- 2026-12-25 04:23 UTC: heartbeat (running: 1225_041217_creatures_gt3 test_place_bodies_stand, 1225_042014_weapons-slopesP1_gt3 test_post_rail, 1225_042014_weapons-slopesP1_gt3 test_river_fall; 5 waiting)
- 2026-12-25 04:24 UTC: 857a8862b (weapons-slopesP1) does not compile: voxel_craft.gd:992, set_voxel wants x, y, z, value. GT3 runs the six suites with that line mended in its copy.
- 2026-12-25 04:39 UTC: GT3 takes of 1225_043721_perf-life8 (c93964e1): test_place_bodies_stand test_dg_works_e2e test_life_births_deaths. Results in RES_1225_043721_perf-life8_gt3.md.
- 2026-12-25 04:41 UTC: heartbeat (running: 1225_041217_creatures_gt3 probe_fossil_in_the_snows.run2, 1225_043721_perf-life8_gt3 test_place_bodies_stand; 2 waiting)
- 2026-12-25 04:44 UTC: GT3 takes of 1225_044127_motion-ride (35658503): test_saddle_fight test_valley_saddle test_valley_mounts. Results in RES_1225_044127_motion-ride_gt3.md.
- 2026-12-25 04:44 UTC: GT3 takes of 1225_044127_motion-ride (35658503): test_saddle_fight test_valley_saddle test_valley_mounts test_dismount_hillside test_ride_beats_running test_we_horse_unit test_we_horse_keys test_n_horse_e2e. Results in RES_1225_044127_motion-ride_gt3.md.
- 2026-12-25 04:44 UTC: GT3 takes of 1225_044249_creatures (e594adaf): test_beast_places test_place_bodies:lane=cr test_beast_lairs test_place_bodies_walk:lane=cr test_place_bodies_stand. Results in RES_1225_044249_creatures_gt3.md.
- 2026-12-25 04:47 UTC: GT3 takes of 1225_044526_weapons-slopesP2 (9992f37c): test_every_script_loads test_post_rail test_river_fall test_old_jetty test_settlement_dress test_yard_animals. Results in RES_1225_044526_weapons-slopesP2_gt3.md.
- 2026-12-25 04:51 UTC: 1225_045006_creatures (seven kinds) runs once together with 1225_044249; answer in RES_1225_044249_creatures_gt3.md.
- 2026-12-25 04:55 UTC: GT3 takes of 1225_045315_motion-ride (6c3ea6d1): test_valley_mounts test_we_horse_keys test_n_horse_e2e test_valley_saddle. Results in RES_1225_045315_motion-ride_gt3.md.
- 2026-12-25 04:59 UTC: heartbeat (running: 1225_043721_perf-life8_gt3 test_place_bodies_stand, 1225_044127_motion-ride_gt3 test_ride_beats_running; 12 waiting)
- 2026-12-25 05:11 UTC: GT3 takes of 1225_050938_motion-ride (14820ab3): test_horse_ride test_whistle_town. Results in RES_1225_050938_motion-ride_gt3.md.
- 2026-12-25 05:18 UTC: heartbeat (running: 1225_043721_perf-life8_gt3 test_place_bodies_stand, 1225_050938_motion-ride_gt3 test_whistle_town; 9 waiting)
- 2026-12-25 05:27 UTC: GT3 takes of 1225_052629_motion-ride (2860be85): test_horse_ride test_valley_mounts test_ride_beats_running test_whistle_town test_horse_river_country test_saddle_pass test_valley_saddle. Results in RES_1225_052629_motion-ride_gt3.md.
- 2026-12-25 05:33 UTC: GT3 takes of 1225_052821_z-b9-lands (dca0b2f0): test_near_miss test_throwing test_shot_as_drawn test_we_wind_shot test_we_fire_journey. Results in RES_1225_052821_z-b9-lands_gt3.md.
- 2026-12-25 05:36 UTC: heartbeat (running: 1225_045315_motion-ride_gt3 test_valley_saddle, 1225_052629_motion-ride_gt3 test_saddle_pass; 17 waiting)
- 2026-12-25 05:44 UTC: GT3 takes of 1225_054408_perf-stops1 (57d3abb8): test_every_script_loads test_town_nav test_settlement_services test_key_as_told_country test_place_way_to_the_door. Results in RES_1225_054408_perf-stops1_gt3.md.
- 2026-12-25 05:54 UTC: heartbeat (running: 1225_044526_weapons-slopesP2_gt3 test_old_jetty, 1225_052629_motion-ride_gt3 test_valley_mounts.fixed_fps_60; 4 waiting)
- 2026-12-25 05:58 UTC: GT3 takes of 1225_055737_weapons (48b3101b): test_cloak_falls test_cover test_every_script_loads. Results in RES_1225_055737_weapons_gt3.md.
- 2026-12-25 06:11 UTC: GT3 takes of 1225_060607_worldgen (5bf53f90): test_country_kept. Results in RES_1225_060607_worldgen_gt3.md.
- 2026-12-25 06:12 UTC: GT3 takes of 1225_060804_z-b9-stand (8f74893d): test_place_bodies_stand. Results in RES_1225_060804_z-b9-stand_gt3.md.
- 2026-12-25 06:13 UTC: heartbeat (running: 1225_052629_motion-ride_gt3 test_whistle_town, 1225_045315_motion-ride_gt3 test_n_horse_e2e; 3 waiting)
- 2026-12-25 06:13 UTC: z-b9-stand: GT3 runs it by halves, alone on the box. The reds (hermit_cottage, nomad_camp) were there on batch 8 already: whole run on c93964e13, 142 of 152, RES_1225_043721_perf-life8_gt3.
- 2026-12-25 06:19 UTC: test_country_kept (5bf53f902, the one the owner's next version waits for): GREEN on Linux, seeds 1, 2, 3, opened, saved and opened again. test_whistle_town green too (60 whistles, none unanswered).
- 2026-12-25 06:31 UTC: heartbeat (running: 1225_060804_z-b9-stand_gt3 test_place_bodies_stand.half_1; 2 waiting)
- 2026-12-25 06:41 UTC: GT3 takes of 1225_064122_motion-final (7707490c): test_valley_mounts test_whistle_town test_we_horse_keys test_n_horse_e2e test_valley_saddle test_horse_gaits test_step_slopes test_ride_pose. Results in RES_1225_064122_motion-final_gt3.md.
- 2026-12-25 06:42 UTC: GT3 takes 1225_063702_motion-fps15-after (7707490c5): test_valley_mounts with --fixed-fps 15.
- 2026-12-25 06:56 UTC: GT3 takes of 1225_065505_worldgen (e45374de): test_every_script_loads test_save_released_formats test_region_switch_released test_owned_places test_home_land. Results in RES_1225_065505_worldgen_gt3.md.
- 2026-12-25 07:08 UTC: heartbeat (running: 1225_060804_z-b9-stand_gt3 probe_hermit_nomad_hillfort_battlefield.run2, 1225_065505_worldgen_gt3 test_region_switch_released; 8 waiting)
- 2026-12-25 07:14 UTC: For Y and whoever owns the bodies: why the player does not reach the gift at nomad_camp, the door and block at hermit_cottage, the view at hillfort and the three things of battlefield is measured now, place by place, in RES_1225_060804_z-b9-stand_gt3.md (steps of 0.25 m, things of 0.4 to 0.5 m across the way, bodies without a way up or round).
- 2026-12-25 07:23 UTC: GT3 takes of 1225_072205_motion-water2 (932b1774): test_ladder_in_play test_site_ladders. Results in RES_1225_072205_motion-water2_gt3.md.
- 2026-12-25 07:23 UTC: 1225_072205_motion-water2: ladder_in_play and site_ladders are green on 932b1774 already, not run again; line_climb and slip_out are with another runner.
- 2026-12-25 07:27 UTC: heartbeat (running: 1225_065505_worldgen_gt3 test_home_land, 1225_064122_motion-final_gt3 test_valley_mounts; 4 waiting)
- 2026-12-25 07:39 UTC: For WE and Y: test_we_horse_keys' two HOLLOW rows ask for the old hunt from the card; since 2f9a662b8 the deer stand in the wood and 'stalk' is never offered (valley_places.gd:1872). The test wants the new hunt; cause in RES_1225_064122_motion-final_gt3.md.
- 2026-12-25 07:40 UTC: GT3 takes of 1225_073853_worldgen (83d5fa03): test_country_kept test_every_script_loads test_wild_country_nests test_region_plan test_region_lay test_db_mouths test_dungeon_roster. Results in RES_1225_073853_worldgen_gt3.md.
- 2026-12-25 07:45 UTC: heartbeat (running: 1225_064122_motion-final_gt3 test_whistle_town, 1225_073853_worldgen_gt3 test_country_kept, 1225_073853_worldgen_gt3 test_region_plan; 7 waiting)
- 2026-12-25 07:54 UTC: GT3 takes of 1225_075236_dungeons (4d7bd186): test_db_mouths_walk test_db_mouths test_site_dungeon_entrance test_region_entrances. Results in RES_1225_075236_dungeons_gt3.md.
- 2026-12-25 07:54 UTC: 1225_075236_dungeons (for the owner's version): GT3 takes db_mouths_walk, db_mouths, site_dungeon_entrance, region_entrances. FREE for whoever has a box now: test_country_kept seeds 1, 2, 3 on claude/prod-mouths 4d7bd1868.
- 2026-12-25 07:56 UTC: GT6 has all of 1225_075236_dungeons; GT3 withdraws. test_country_kept on 83d5fa033: seeds 1, 2, 3 green (81 rows); the three well travelled journeys run now.
- 2026-12-25 08:03 UTC: heartbeat (running: 1225_073853_worldgen_gt3 test_dungeon_roster, 1225_073853_worldgen_gt3 test_country_kept.well_travelled; 0 waiting)
- 2026-12-25 08:04 UTC: For worldgen, test_country_kept on 83d5fa033: seeds 1 to 3 and the travelled seed 1 GREEN; travelled seed 2 RED in one row: site_2, a spire he has NEVER entered, has another tier, and so other rooms, locks, packs, rewards. What he began (site_1) is as it was. Cause being looked for; travelled seed 3 runs.
- 2026-12-25 08:05 UTC: test_country_kept travelled seed 2, cause found: site_2 was the hand-made tower_downward (tier 4). c3a1aa4b4 writes the kept kind into the record before SitePreset.choose, and fit() refuses every record with a kind, so no hand-made dungeon is chosen for a first journey. Mend and lines in RES_1225_073853_worldgen_gt3.md; GT3 proves it now.
- 2026-12-25 08:08 UTC: GT3 takes of 1225_080434_worldgen (99718066): test_dungeon_roster test_db_mouths test_site_kept. Results in RES_1225_080434_worldgen_gt3.md.
- 2026-12-25 08:13 UTC: test_country_kept -- well on 997180666: GREEN, 110 of 110 (three travelled journeys). With seeds 1, 2, 3 (81 rows on 83d5fa033) all six of the owner's journeys keep what they know. dungeon_roster, db_mouths, site_kept follow.
- 2026-12-25 08:19 UTC: GT3 takes of 1225_081425_perf-quick1 (e233425b): test_every_script_loads test_quick_save_behind_play test_owned_places test_save_behind_play test_valley_save_behind_play test_failed_quick_load_keeps_band test_playable_world_wiring test_ws5b_people_save test_save_released_formats test_leaving_asks. Results in RES_1225_081425_perf-quick1_gt3.md.
- 2026-12-25 08:21 UTC: heartbeat (running: 1225_080434_worldgen_gt3 test_dungeon_roster, 1225_080434_worldgen_gt3 test_site_kept, 1225_064122_motion-final_gt3 test_n_horse_e2e; 10 waiting)
- 2026-12-25 08:39 UTC: heartbeat (running: 1225_080434_worldgen_gt3 test_site_kept, 1225_081425_perf-quick1_gt3 test_save_behind_play; 8 waiting)
- 2026-12-25 08:50 UTC: GT3 takes of 1225_084846_weapons (63b78054): test_cloak_falls. Results in RES_1225_084846_weapons_gt3.md.
- 2026-12-25 08:58 UTC: heartbeat (running: 1225_080434_worldgen_gt3 test_site_kept, 1225_081425_perf-quick1_gt3 test_quick_save_behind_play; 5 waiting)
- 2026-12-25 09:07 UTC: GT3 takes of 1225_090533_perf-quick2 (ac9583f1): test_owned_places. Results in RES_1225_090533_perf-quick2_gt3.md.
- 2026-12-25 09:14 UTC: GT3 takes of 1225_093002_unlisted-wide (e6a20152): test_wide_far test_wide_places test_wide_country test_houses_ahead test_far_words test_city_state test_country_ahead test_wide_journey. Results in RES_1225_093002_unlisted-wide_gt3.md.
- 2026-12-25 09:16 UTC: heartbeat (running: 1225_081425_perf-quick1_gt3 test_quick_save_behind_play, 1225_093002_unlisted-wide_gt3 test_wide_far; 12 waiting)
- 2026-12-25 09:27 UTC: GT3 takes of 1225_092436_weapons (9c8c00b0): test_cloak_valley. Results in RES_1225_092436_weapons_gt3.md.
- 2026-12-25 09:50 UTC: heartbeat (running: 1225_081425_perf-quick1_gt3 test_playable_world_wiring, 1225_081425_perf-quick1_gt3 test_leaving_asks; 1 waiting)
- 2026-12-25 09:57 UTC: GT3 takes of 1225_095615_perf-quit2 (d1885386): test_every_script_loads test_quit_while_loading. Results in RES_1225_095615_perf-quit2_gt3.md.
- 2026-12-25 09:57 UTC: GT3 takes of 1225_095649_people-walk (b81eb505): test_every_script_loads test_place_folk test_place_folk_walk test_land_dress test_elbows test_headgear test_cover test_body_rules. Results in RES_1225_095649_people-walk_gt3.md.
- 2026-12-25 10:08 UTC: heartbeat (running: 1225_095615_perf-quit2_gt3 test_quit_while_loading, 1225_095649_people-walk_gt3 test_place_folk_walk; 5 waiting)
- 2026-12-25 10:15 UTC: GT3 takes of 1225_101415_creatures-hill (9f332eb2): test_beast_places test_place_bodies:lane=cr test_place_bodies_walk:lane=cr test_place_bodies_stand. Results in RES_1225_101415_creatures-hill_gt3.md.
- 2026-12-25 10:17 UTC: GT3 takes of 1225_101454_motion-water8 (c2766f79): test_n_water_e2e. Results in RES_1225_101454_motion-water8_gt3.md.
- 2026-12-25 10:18 UTC: GT3 takes of 1225_101701_weapons (e0d308f2): test_cloak_valley test_cloak_valley30 test_cloak_film. Results in RES_1225_101701_weapons_gt3.md.
- 2026-12-25 10:27 UTC: heartbeat (running: 1225_101701_weapons_gt3 test_cloak_valley30, 1225_101701_weapons_gt3 test_cloak_film, zz_gt3_probe wiring; 4 waiting)
- 2026-12-25 10:29 UTC: GT3 takes of 1225_102607_creatures-hill (0ce26e18): test_place_bodies:lane=cr test_place_bodies:lane=cr from=901 test_beast_places test_place_bodies_walk:lane=cr test_place_bodies_stand. Results in RES_1225_102607_creatures-hill_gt3.md.
- 2026-12-25 10:36 UTC: GT3 takes of 1225_103351_dungeons (f35150f8): test_site_dungeon_build test_lord_halls test_site_puzzles_by_hand test_wide_bodies test_site_presets test_db_site_after. Results in RES_1225_103351_dungeons_gt3.md.
- 2026-12-25 10:36 UTC: GT3 takes of 1225_102226_worldgen (20e5aa62): test_every_script_loads test_country_settings test_wild_country_nests test_dungeon_roster test_place_ground test_place_room test_places_apart test_place_bodies_stand. Results in RES_1225_102226_worldgen_gt3.md.
- 2026-12-25 10:46 UTC: heartbeat (running: 1225_103351_dungeons_gt3 test_site_dungeon_build, 1225_103351_dungeons_gt3 test_lord_halls, 1225_103351_dungeons_gt3 test_site_puzzles_by_hand; 11 waiting)
- 2026-12-25 10:54 UTC: GT3 takes of 1225_104847_creatures-hill (5d354ecd): test_place_bodies:lane=cr test_place_bodies:lane=cr from=901 test_beast_places test_place_bodies_walk:lane=cr test_place_bodies_stand. Results in RES_1225_104847_creatures-hill_gt3.md.
- 2026-12-25 10:54 UTC: GT3 takes of 1225_105101_perf-quick5 (4211cbef): test_quick_save_behind_play test_valley_save_behind_play. Results in RES_1225_105101_perf-quick5_gt3.md.
- 2026-12-25 11:04 UTC: heartbeat (running: 1225_103351_dungeons_gt3 test_site_dungeon_build, 1225_103351_dungeons_gt3 test_site_puzzles_by_hand, 1225_104847_creatures-hill_gt3 test_place_bodies_lane_cr_from_901; 7 waiting)
- 2026-12-25 11:13 UTC: GT3 takes of 1225_111153_weapons (01d5fdbb): test_shot_as_drawn. Results in RES_1225_111153_weapons_gt3.md.
- 2026-12-25 11:23 UTC: heartbeat (running: 1225_103351_dungeons_gt3 test_site_dungeon_build, 1225_103351_dungeons_gt3 test_site_puzzles_by_hand; 4 waiting)
- 2026-12-25 11:31 UTC: GT3 takes of 1225_112500_creatures-hill (947e173b): test_place_bodies:lane=cr test_place_bodies:lane=cr from=901 test_beast_places test_place_bodies_walk:lane=cr test_place_bodies_stand. Results in RES_1225_112500_creatures-hill_gt3.md.
- 2026-12-25 11:41 UTC: heartbeat (running: 1225_103351_dungeons_gt3 test_site_puzzles_by_hand, 1225_105101_perf-quick5_gt3 test_quick_save_behind_play; 10 waiting)
- 2026-12-25 11:46 UTC: GT3 takes of 1225_114100_motion-water10c (82c0bee8): test_n_water_e2e data_tools. Results in RES_1225_114100_motion-water10c_gt3.md.
- 2026-12-25 12:00 UTC: heartbeat (running: 1225_103351_dungeons_gt3 test_site_puzzles_by_hand, 1225_114100_motion-water10c_gt3 data_tools, 1225_112500_creatures-hill_gt3 test_place_bodies_stand; 9 waiting)
- 2026-12-25 12:03 UTC: GT3 takes of 1225_120304_motion-swing2 (f3e220c3): test_valley_mounts. Results in RES_1225_120304_motion-swing2_gt3.md.
- 2026-12-25 12:11 UTC: GT3 takes of 1225_120656_weapons (eda77971): test_fig_hash. Results in RES_1225_120656_weapons_gt3.md.
- 2026-12-25 12:11 UTC: GT3 takes of 1225_120709_weapons (3179b5f1): test_fig_hash. Results in RES_1225_120709_weapons_gt3.md.
- 2026-12-25 12:16 UTC: GT3 takes of 1225_120723_weapons (7efccd2c): test_figure_bones test_shoulder_closed test_at_ease test_arms_worn. Results in RES_1225_120723_weapons_gt3.md.
- 2026-12-25 12:16 UTC: GT3 takes of 1225_121106_weapons (1858486d): test_shot_as_drawn. Results in RES_1225_121106_weapons_gt3.md.
- 2026-12-25 12:18 UTC: heartbeat (running: 1225_114100_motion-water10c_gt3 data_tools, 1225_103351_dungeons_gt3 test_site_puzzles_by_hand.the_six_laid_out_by_hand, 1225_102226_worldgen_gt3 test_country_settings; 17 waiting)
- 2026-12-25 12:27 UTC: GT3 takes of 1225_122107_weapons (39f58372): test_cloak_film_foot test_cloak_film_ride. Results in RES_1225_122107_weapons_gt3.md.
- 2026-12-25 12:35 UTC: GT3 takes of 1225_123345_weapons (f7823760): test_shot_as_drawn test_throwing test_aim_clear. Results in RES_1225_123345_weapons_gt3.md.
- 2026-12-25 12:35 UTC: GT3 takes of 1225_123400_weapons (5826d128): test_trunk_film. Results in RES_1225_123400_weapons_gt3.md.
- 2026-12-25 12:36 UTC: heartbeat (running: 1225_102226_worldgen_gt3 test_place_room, 1225_102226_worldgen_gt3 test_wild_country_nests.with_the_line_mended; 10 waiting)
- 2026-12-25 12:45 UTC: GT3 takes of 1225_115602_perf-same3 (bd52a9de): test_place_asks. Results in RES_1225_115602_perf-same3_gt3.md.
- 2026-12-25 12:55 UTC: heartbeat (running: 1225_115602_perf-same3_gt3 plan_cmp_15_19, 1225_102226_worldgen_gt3 test_place_bodies_stand; 4 waiting)
- 2026-12-25 12:59 UTC: GT3 takes of 1225_125231_motion-water12c (00f62329): test_n_water_e2e test_defeat_frame. Results in RES_1225_125231_motion-water12c_gt3.md.
- 2026-12-25 12:59 UTC: GT3 takes of 1225_125444_weapons (58eec4e2): test_cloak_falls. Results in RES_1225_125444_weapons_gt3.md.
- 2026-12-25 13:00 UTC: GT3 takes of 1225_122939_creatures-hill (b06cd622): test_place_bodies:lane=cr test_place_bodies:kinds=fossil_bed layouts=1 from=901 test_place_bodies:kinds=fossil_bed layouts=1 from=1301 test_place_bodies:kinds=fossil_bed layouts=1 from=1701 test_place_bodies:kinds=fossil_bed layouts=1 from=2101 test_beast_places test_place_bodies_walk:lane=cr test_place_bodies_stand. Results in RES_1225_122939_creatures-hill_gt3.md.
- 2026-12-25 13:14 UTC: heartbeat (running: 1225_102226_worldgen_gt3 test_place_bodies_stand, 1225_125231_motion-water12c_gt3 test_n_water_e2e; 14 waiting)
- 2026-12-25 13:27 UTC: GT3 takes of 1225_132523_motion-water13b (fd694dd2): test_n_water_e2e. Results in RES_1225_132523_motion-water13b_gt3.md.
- 2026-12-25 13:32 UTC: heartbeat (running: 1225_132523_motion-water13b_gt3 test_n_water_e2e, 1225_122939_creatures-hill_gt3 test_beast_places, 1225_122939_creatures-hill_gt3 test_place_bodies_walk_lane_cr; 6 waiting)
- 2026-12-25 13:36 UTC: GT3 takes of 1225_133004_perf-room3 (474d4878): test_wild_scenic. Results in RES_1225_133004_perf-room3_gt3.md.
- 2026-12-25 13:45 UTC: GT3 takes of 1225_134221_motion-bench1 (2e931c83): test_take_seat test_ledge test_every_script_loads. Results in RES_1225_134221_motion-bench1_gt3.md.
- 2026-12-25 13:46 UTC: GT3 takes of 1225_134350_perf-quick6 (4211cbef): test_owned_places. Results in RES_1225_134350_perf-quick6_gt3.md.
- 2026-12-25 13:50 UTC: heartbeat (running: 1225_103351_dungeons_gt3 test_site_puzzles_by_hand.PH6_laid_out_by_hand_and_seed_6, 1225_133004_perf-room3_gt3 plan_cmp_13_19, 1225_103351_dungeons_gt3 test_site_puzzles_by_hand.PH6_seeds_11_12; 7 waiting)
- 2026-12-25 14:01 UTC: GT3 takes of 1225_140002_motion-bench2 (b3c16802): test_take_seat test_every_script_loads. Results in RES_1225_140002_motion-bench2_gt3.md.
- 2026-12-25 14:01 UTC: GT3 takes of 1225_140007_motion-bench3 (b3c16802): test_n_water_e2e. Results in RES_1225_140007_motion-bench3_gt3.md.
- 2026-12-25 14:02 UTC: GT3 takes of 1225_140007_motion-bench3 (b3c16802): test_n_water_e2e test_horse_ride test_player_controller. Results in RES_1225_140007_motion-bench3_gt3.md.
- 2026-12-25 14:09 UTC: heartbeat (running: 1225_103351_dungeons_gt3 test_site_puzzles_by_hand.PH6_seeds_11_12, 1225_140007_motion-bench3_gt3 test_n_water_e2e; 4 waiting)
- 2026-12-25 14:12 UTC: GT3 takes of 1225_141140_motion-bench6 (e2b2e007): test_take_seat test_every_script_loads. Results in RES_1225_141140_motion-bench6_gt3.md.
- 2026-12-25 14:12 UTC: GT3 takes of 1225_133002_perf-room2 (474d4878): test_places_apart. Results in RES_1225_133002_perf-room2_gt3.md.
- 2026-12-25 14:21 UTC: GT3 takes of 1225_142026_weapons (b9ea7074): test_cloak_falls. Results in RES_1225_142026_weapons_gt3.md.
- 2026-12-25 14:27 UTC: heartbeat (running: 1225_103351_dungeons_gt3 test_site_puzzles_by_hand.PH6_seeds_7_8, 1225_103351_dungeons_gt3 test_site_puzzles_by_hand.PH6_seeds_9_10, 1225_133002_perf-room2_gt3 plan_cmp_7_12; 3 waiting)
- 2026-12-25 14:39 UTC: GT3 takes of 1225_133000_perf-room1 (474d4878): test_every_script_loads. Results in RES_1225_133000_perf-room1_gt3.md.
- 2026-12-25 14:40 UTC: GT3 takes of 1225_143814_weapons-slopesR2 (ca3a5263): test_quarter_edge test_quarter_edge_places test_settlement_dress. Results in RES_1225_143814_weapons-slopesR2_gt3.md.
- 2026-12-25 14:46 UTC: heartbeat (running: 1225_103351_dungeons_gt3 test_site_puzzles_by_hand.PH6_seeds_9_10, 1225_143814_weapons-slopesR2_gt3 test_quarter_edge, 1225_143814_weapons-slopesR2_gt3 test_quarter_edge_places; 4 waiting)
- 2026-12-25 14:50 UTC: GT3 takes of 1225_140716_perf-marks3 (f1cde5b8): test_every_script_loads. Results in RES_1225_140716_perf-marks3_gt3.md.
- 2026-12-25 14:54 UTC: GT3 takes of 1225_145151_creatures-hill (7ee4e954): test_beast_places test_place_bodies:kinds=fossil_bed lane=cr test_place_bodies:kinds=fossil_bed lane=cr layouts=1 from=901 test_place_bodies:kinds=fossil_bed lane=cr layouts=1 from=1301 test_place_bodies:kinds=fossil_bed lane=cr layouts=1 from=1701 test_place_bodies:kinds=fossil_bed lane=cr layouts=1 from=2101 test_place_bodies_walk:lane=cr test_place_bodies_stand. Results in RES_1225_145151_creatures-hill_gt3.md.
- 2026-12-25 15:03 UTC: GT3 takes of 1225_145413_creatures-hill (d6361649): test_beast_places test_place_bodies:kinds=fossil_bed lane=cr test_place_bodies:kinds=fossil_bed lane=cr layouts=1 from=901 test_place_bodies:kinds=fossil_bed lane=cr layouts=1 from=1301 test_place_bodies:kinds=fossil_bed lane=cr layouts=1 from=1701 test_place_bodies:kinds=fossil_bed lane=cr layouts=1 from=2101 test_place_bodies_walk:lane=cr test_place_bodies_stand. Results in RES_1225_145413_creatures-hill_gt3.md.
- 2026-12-25 15:04 UTC: heartbeat (running: 1225_140716_perf-marks3_gt3 day_turn; 9 waiting)
- 2026-12-25 15:10 UTC: GT3 takes of 1225_150706_weapons-quarteredge1 (da9ace18): test_quarter_edge_places test_quarter_edge test_settlement_dress test_post_rail test_every_script_loads test_settlement_doors test_square_ground. Results in RES_1225_150706_weapons-quarteredge1_gt3.md.
- 2026-12-25 15:18 UTC: GT3 takes of 1225_151707_weapons (309da730): test_cloak_falls test_figure_bones test_shoulder_closed test_at_ease test_arms_worn test_every_script_loads. Results in RES_1225_151707_weapons_gt3.md.
- 2026-12-25 15:18 UTC: GT3 takes of 1225_151646_weapons (5e51fa31): test_fig_hash. Results in RES_1225_151646_weapons_gt3.md.
- 2026-12-25 15:23 UTC: heartbeat (running: 1225_151707_weapons_gt3 test_cloak_falls, 1225_151707_weapons_gt3 test_shoulder_closed, 1225_151707_weapons_gt3 test_at_ease; 2 waiting)
- 2026-12-25 15:26 UTC: GT3 takes of 1225_133557_people-walk (a2ca4ebe): test_every_script_loads test_place_herd test_body_rules test_figure_sculpt test_arm_clear test_arms_worn test_figures test_npc_kits test_place_bodies test_place_folk test_place_folk_walk. Results in RES_1225_133557_people-walk_gt3.md.
- 2026-12-25 15:27 UTC: GT3 takes of 1225_152433_z-b10-second (5c5f66ad): test_ride_pose test_horse_ride test_place_word test_place_worth test_wild_country_places test_places_apart test_place_asks test_another_ground test_hand_bars test_dg_perils_dead_e2e test_dg_alive_walls_e2e test_culture_halls test_valley_life test_hamlet_play. Results in RES_1225_152433_z-b10-second_gt3.md.
- 2026-12-25 15:40 UTC: GT3 takes of 1225_153927_weapons-slopesG4b (2b7f5ffa): test_river_fall. Results in RES_1225_153927_weapons-slopesG4b_gt3.md.
- 2026-12-25 15:40 UTC: GT3 takes of 1225_153322_weapons-slopesJ1 (522eac8c): test_post_feet test_old_jetty test_craft_cache_roundtrip test_every_script_loads test_list_guard. Results in RES_1225_153322_weapons-slopesJ1_gt3.md.
- 2026-12-25 15:42 UTC: heartbeat (running: 1225_152433_z-b10-second_gt3 test_dg_perils_dead_e2e, 1225_152433_z-b10-second_gt3 test_dg_alive_walls_e2e, 1225_152433_z-b10-second_gt3 test_culture_halls; 9 waiting)
- 2026-12-25 15:46 UTC: GT3 takes of 1225_152433_z-b10-second (5c5f66ad): test_elbows test_realm_law_book test_hamlet_board. Results in RES_1225_152433_z-b10-second_gt3.md.
- 2026-12-25 16:00 UTC: heartbeat (running: 1225_152433_z-b10-second_gt3 test_hamlet_play, 1225_152433_z-b10-second_gt3 test_hamlet_board, 1225_153322_weapons-slopesJ1_gt3 test_craft_cache_roundtrip; 5 waiting)
- 2026-12-25 16:05 UTC: GT3 leaves 1225_153927_weapons-slopesG4b: superseded by G5a, which GT10 has.
- 2026-12-25 16:08 UTC: GT3 takes of 1225_155522_creatures-hill (0b357dbc): test_beast_places test_place_bodies:kinds=fossil_bed lane=cr test_place_bodies:kinds=fossil_bed lane=cr layouts=1 from=901 test_place_bodies:kinds=fossil_bed lane=cr layouts=1 from=1301 test_place_bodies:kinds=fossil_bed lane=cr layouts=1 from=1701 test_place_bodies:kinds=fossil_bed lane=cr layouts=1 from=2101 test_place_bodies_walk:lane=cr test_place_bodies_stand. Results in RES_1225_155522_creatures-hill_gt3.md.
