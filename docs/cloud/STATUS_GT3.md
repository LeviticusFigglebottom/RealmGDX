# STATUS GT3 (cloud test runner: motion*, weapons*, creatures*, worldgen*, people*)

## Now
| part | branch | commit | state | gates | PC must look at |
|---|---|---|---|---|---|
| runner | - | - | toolchain built; up to 4 jobs on 4 cores, own XDG_DATA_HOME each, 900 s guard (2400 s for test_ride_roads); before starting anything GT3 checks that GT has not | - | - |
| answered | - | - | 131153_weapons-reach, 130159_motionhorse (ride_roads 3 seeds red), 130206_motionsolids (warband tick timing ~1.2-2x base), 130906_motionsheathe (ride_pose 37/44: no sword in hand), addendum to GT's 131142_weapons | - | war band 20-member tick on the PC (fix-prop-solids vs 7e1c3003) |
| running | claude/prod-worldgen2, claude/fix-prop-solids | bc60d395, 6deb8e23 | 140902_worldgen (ways set=0..4 + 14 suites), 141603_motionsolids2 | - | - |
| left to GT | - | - | 122721_worldgen, 125723_worldgen (only the parts GT already started: 140902 replaces the rest), 132557_weapons (GT runs it), 100137 weapons-table jobs | - | - |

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
