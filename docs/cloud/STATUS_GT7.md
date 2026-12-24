# STATUS GT7 (cloud test runner: z*, one*, claude/one and its feeder, claude/pc-one-*, claude/cloud-*)

## HANDOFF 23 Dec
(kept true by GT7 while it runs; written 23 Dec 20:10 UTC; the next steps renewed 24 Dec 17:12 UTC)

**What is where**
| thing | state |
|---|---|
| `claude/cloud-gt7-driver` f442bcf4d | the runner's scripts, `tools/ci/cloud_runner/` with a README; tools only, not run in CI; no need to merge it |
| no other branch | GT7 only tests: everything found is in `gate/RES_*.md` |

**Finished today** (each in its `gate/RES_<name>.md`): 072905_one-batch1, 070900_z-next3 (closed), z-next4_core (818bd4e47, closed when the trunk moved), 124256, 132446, 145409, 145422, 150748, 181525 (prod-slopes-keep), 172749_motion-stand, and rows 1 to 228 of 155637_one-playtest3 with the lead's named suites on the frozen 5ab9c11bf.

**Next steps, in order** (QUEUE.md of 24 Dec 14:20 ET; written 19:15 UTC)
1. Playtest rows, then rows of the open country, in parts, each in its own `RES_<request>_gt7.md`.
2. Between them the core of `claude/cloud-z-next5` c51d725a4 (it goes into pc-country), reds compared with claude/one 37ceeb025.
3. next6's lanes, all FREE FOR ALL until a part is named: 180604 (N), 181222 (DG), 013500 (WE, ffa345176), 025000 (MQ), 023339 (PR), 011800 (DB). Their trees stand here.

**Known reds, not to be hunted again**
- `test_ws8_dungeon_occupants` W3 (the spider's web): old, on every tree. `test_ai_round_three` R3-PERF-02: red on this box even alone (with a rig build 20 to 22 ms, 16 allowed).
- `test_esc_takes_the_top` ET5: the test's planted menu no longer bites since Y's guard; the game is right (RES_z-next4_core.md).
- `test_fix_companions` on 818bd4e47: true, mended by 060583e7. `test_house_room` (imperial cottages): mended in batch 3. `test_at_ease` crossbow row 14.9 cm of 14: known to the lead.
- Timings that turn red with jobs beside and were level alone: `test_valley_matter_perf`, `test_valley_mounts` PERF. `test_valley_deeds_live` "the card closes": a race with the arrest card (1 of 3).
- `test_ways_ridden` set 0: slow, not missing; house prefabs grow one at a time on under 12 threads.
- Open on prod-slopes-keep: `test_border_walk` BW1 (five of 72 ways out blocked) and BW3 (one ray, ground 1); no clear ground for the minstrel in land 1515112798 and the stable in land 987654321 on dc2e9abb1.

**Decisions and traps**
- A red is only called old or load after a run on the base, or alone in turn with it. The shells share 13.4 GB: 3 to 4 suites at a time, builds one by one.
- The box is wiped when the session ends: toolchain about 12 minutes from nothing, 1 to 2 for each further commit.
- `gate/RES_*` is written from the runner's own results, never by hand, except the notes at its top.

**Waiting for**: the new playtest sha (5ab9c11bf is thawed, lead 14:32 ET: no whole round on it anew); the lead's word which test is meant by `test_z_opening_play` (it exists on no branch).

<!-- end of handoff -->

## Log
- 2026-12-23 06:57 UTC: GT7 session started (4 cores, 15 GB). Building the Linux toolchain next.
- heartbeat 2026-12-23 07:20 UTC. 1223_024748_lead-one: 0 green, 0 red, 210 to go; 1223_070900_z-next3: 18 green, 1 red, 422 to go
- heartbeat 2026-12-23 07:34 UTC. 1223_024748_lead-one: 0 green, 0 red, 210 to go; 1223_070900_z-next3: 52 green, 2 red, 387 to go
- 2026-12-23 09:58 UTC: GT7 session started; building the Linux toolchain next.
- 2026-12-23 10:01 UTC: GT7 carries on from the session that stopped at 07:34. Order: 1223_072905_one-batch1 (pc-one-batch1 5bd352fbf, taken now), then the 388 rows left of 1223_070900_z-next3 on ae3aa30aa (war, siege and crown rows first), then the 210 rows of 1223_024748_lead-one on claude/one 022f0390. A new small request passes them.
- heartbeat 2026-12-23 10:16 UTC. 1223_072905_one-batch1: 0 green, 0 red, 34 to go; 1223_070900_z-next3: 0 green, 0 red, 389 to go; 1223_024748_lead-one: 0 green, 0 red, 210 to go
- 2026-12-23 10:20 UTC: **For Z: next3 ae3aa30aa ships stale caches (test_data_packs and shipped_cache_check red); it wants a new bake.** RES_1223_070900_z-next3.md. The other suites run now.
- 2026-12-23 10:28 UTC: GT7 takes 1223_102725_one-batch2 (41c75b6c3), after batch1 and ahead of the z-next3 rows; its own realm_voxel is being built.
- heartbeat 2026-12-23 10:33 UTC. 1223_072905_one-batch1: 10 green, 1 red, 23 to go; 1223_102725_one-batch2: 0 green, 0 red, 32 to go; 1223_070900_z-next3: 0 green, 2 red, 388 to go; 1223_024748_lead-one: 0 green, 0 red, 210 to go
- heartbeat 2026-12-23 10:49 UTC. 1223_072905_one-batch1: 19 green, 1 red, 15 to go; 1223_102725_one-batch2: 0 green, 0 red, 32 to go; 1223_070900_z-next3: 0 green, 2 red, 388 to go; 1223_024748_lead-one: 0 green, 0 red, 210 to go
- 2026-12-23 10:59 UTC: GT7 takes 1223_105745_one-batch2b (pc-one-batch2 9f1d60db6). 1223_105754_look-batch2b is GT5's, whose claim was first. 1223_102725_one-batch2 is superseded by the two.
- heartbeat 2026-12-23 11:17 UTC. 1223_072905_one-batch1: 28 green, 5 red, 4 to go; 1223_105745_one-batch2b: 0 green, 0 red, 18 to go; 1223_070900_z-next3: 0 green, 2 red, 388 to go; 1223_024748_lead-one: 0 green, 0 red, 210 to go
- 2026-12-23 11:21 UTC: INBOX 06:25 ET read. **test_ways_ridden set=0 on 5bd352fbf: the place is (60.0, -700.0), road_1, the middle of hamlet_1.** The box is cleared for it: alone on 5bd352fbf now, then alone on pc-one-batch2 9f1d60db6.
- heartbeat 2026-12-23 11:33 UTC. 1223_072905_one-batch1: 29 green, 5 red, 4 to go; 1223_105745_one-batch2b: 0 green, 0 red, 18 to go; 1223_070900_z-next3: 0 green, 2 red, 388 to go; 1223_024748_lead-one: 0 green, 0 red, 210 to go
- 2026-12-23 11:35 UTC: **ways set 0 alone on 5bd352fbf: (60, -700) is there this time, but hamlet_1's gate at (-27.8, -680.1) has no ground.** Same town, same kind of wait. Slow or never: a copy that says what is missing runs after the one on batch2.
- heartbeat 2026-12-23 11:48 UTC. 1223_072905_one-batch1: 29 green, 5 red, 4 to go; 1223_105745_one-batch2b: 0 green, 0 red, 18 to go; 1223_070900_z-next3: 0 green, 2 red, 388 to go; 1223_024748_lead-one: 0 green, 0 red, 210 to go
- 2026-12-23 11:50 UTC: INBOX 06:45 ET read: **GT7 is on cloud-z-next4 bda6215b3, the core profile** (RES_z-next4_core.md); next3, batch1 and batch2b are closed. **ways set 0, three runs, three different places, each the first step into a town (batch1: hamlet_1 twice; batch2 alone: hamlet_3): it looks like a wait at the edge of 60 s, not one page that never comes.** A copy that says what is missing finishes beside the core.
- heartbeat 2026-12-23 12:04 UTC. z-next4_core: 2 green, 0 red, 421 to go; 1223_072905_one-batch1: 30 green, 6 red, 2 to go; 1223_024748_lead-one: 1 green, 0 red, 209 to go
- 2026-12-23 12:10 UTC: **For the lead and worldgen, ways set 0 is settled: slow, not missing.** (60, -700) came after 71.5 s: hamlet_1 waits for 35 house prefabs, and the pager grows one at a time on under 12 threads (region_pager.gd:190). The test also waits its full time twice for a point inside Belorgard that can never be live. All in RES_1223_072905_one-batch1.md. next4: 4 green, 0 red (life_law, voice_slips, war_march, small_crown).
- 2026-12-23 12:11 UTC: INBOX 07:11 ET read: requests on prod-slopes-keep, prod-motion-stand and prod-ui-compass go first here too; none is open now.
- heartbeat 2026-12-23 12:20 UTC. z-next4_core: 32 green, 0 red, 391 to go; 1223_024748_lead-one: 1 green, 0 red, 209 to go
- heartbeat 2026-12-23 12:36 UTC. z-next4_core: 55 green, 2 red, 366 to go; 1223_024748_lead-one: 1 green, 0 red, 209 to go
- 2026-12-23 12:40 UTC: next4 moved to 818bd4e47 (tests only): the rest of the core profile runs on it; 58 green, no red left but test_pad_pages, which runs again.
- heartbeat 2026-12-23 12:52 UTC. 1223_124256_weapons-slopes: 0 green, 0 red, 8 to go; z-next4_core: 63 green, 0 red, 361 to go; 1223_024748_lead-one: 1 green, 0 red, 209 to go
- 2026-12-23 13:03 UTC: **124256_weapons-slopes (prod-slopes-keep 348afa4fe): test_kept_ground red, the stable stands 0.95 m off when the old journey is loaded inside a running new one; opened from the menu all 70 places are right.** RES has a lead. Seven suites to come.
- heartbeat 2026-12-23 13:07 UTC. 1223_124256_weapons-slopes: 4 green, 2 red, 2 to go; z-next4_core: 63 green, 0 red, 361 to go; 1223_024748_lead-one: 1 green, 0 red, 209 to go
- 2026-12-23 13:18 UTC: 124256_weapons-slopes: all eight run, 5 green (test_home_land with them), 3 red, each read in the RES: the stable by quick load, no ground for waystone_cathedral in land 1075298205, a planted fault not caught in belorgard_fit (its base runs).
- heartbeat 2026-12-23 13:23 UTC. 1223_124256_weapons-slopes: 5 green, 3 red, 1 to go; z-next4_core: 93 green, 2 red, 329 to go; 1223_024748_lead-one: 1 green, 0 red, 209 to go
- heartbeat 2026-12-23 13:39 UTC. 1223_132446_weapons-slopes4: 7 green, 2 red, 2 to go; z-next4_core: 101 green, 2 red, 321 to go; 1223_024748_lead-one: 1 green, 0 red, 209 to go
- 2026-12-23 13:45 UTC: 132446_weapons-slopes4 (5f029402e): 9 of 11 green; test_valley_mounts (the stable 8.3 m from the road, 8 allowed) and test_n_water_e2e (the lance from the saddle) red, their base runs now. next4 core: 110 green, 3 red.
- heartbeat 2026-12-23 13:55 UTC. z-next4_core: 123 green, 3 red, 298 to go; 1223_024748_lead-one: 1 green, 0 red, 209 to go
- 2026-12-23 14:04 UTC: INBOX 09:05 ET read: **test_valley_matter_perf alone, six times in turn (818bd4e47, 022f03905), starts as soon as the three running suites end**; nothing else until it is done.
- heartbeat 2026-12-23 14:10 UTC. z-next4_core: 144 green, 4 red, 282 to go; 1223_024748_lead-one: 1 green, 0 red, 209 to go
- 2026-12-23 14:18 UTC: **For the lead and Z: test_valley_matter_perf alone, six in turn, all green: p95 next4 0.979, 0.980, 0.996 ms; claude/one 0.918, 1.041, 0.843 (4 allowed). next4 is not dearer; the red was load. It need not hold the merge.** The core goes on: 141 green, 3 red, each of the other two red on claude/one too.
- 2026-12-23 14:18 UTC: Correction to 14:18: next4 has a fourth red, test_valley_mounts PERF (a ridden tick 156 us, 100 allowed, one job beside). It is a timing too; it now runs alone, twice a side in turn, on 818bd4e47 and 022f03905.
- 2026-12-23 14:23 UTC: INBOX 09:25 ET read: test_valley_mounts runs alone now, three a side. **For Z and the lead, a new red of the trunk: test_esc_takes_the_top, ET5 only (its planted fault not caught; the game's 104 checks pass); two repeats and the old trunk's row follow.**
- heartbeat 2026-12-23 14:26 UTC. z-next4_core: 146 green, 5 red, 283 to go
- heartbeat 2026-12-23 14:42 UTC. z-next4_core: 146 green, 5 red, 278 to go
- 2026-12-23 14:42 UTC: **test_valley_mounts alone, six in turn, all green: ridden tick next4 86.8, 94.8, 93.7 us; old trunk 93.2, 94.6, 88.9 (100 allowed): level.** test_esc_takes_the_top ET5: red 2 of 2 on 818bd4e47, green on 022f03905, so new; its cause is looked for now.
- 2026-12-23 14:43 UTC: **test_esc_takes_the_top ET5 explained: Y's new guard in the pause menu (is_dialogue_open) stands before the one the planted menu is deaf to, so the plant no longer bites. The game is right; two ways to mend the test in RES_z-next4_core.md.**
- 2026-12-23 14:56 UTC: GT7 takes 1223_145409_weapons-slopesMA and 145422_weapons-slopesMB (prod-slopes-keep e8a77e759), ahead of the core. next4/trunk core: 153 green, 5 red.
- heartbeat 2026-12-23 14:58 UTC. 1223_145422_weapons-slopesMB: 0 green, 0 red, 8 to go; 1223_145409_weapons-slopesMA: 0 green, 0 red, 6 to go; z-next4_core: 155 green, 6 red, 266 to go
- heartbeat 2026-12-23 15:14 UTC. 1223_150748_weapons-slopesMD: 0 green, 0 red, 9 to go; 1223_145422_weapons-slopesMB: 3 green, 0 red, 5 to go; 1223_145409_weapons-slopesMA: 3 green, 0 red, 3 to go; z-next4_core: 156 green, 6 red, 265 to go
- heartbeat 2026-12-23 15:30 UTC. 1223_150748_weapons-slopesMD: 1 green, 0 red, 8 to go; 1223_145422_weapons-slopesMB: 3 green, 0 red, 5 to go; 1223_145409_weapons-slopesMA: 4 green, 0 red, 2 to go; z-next4_core: 156 green, 6 red, 265 to go
- heartbeat 2026-12-23 15:45 UTC. 1223_150748_weapons-slopesMD: 5 green, 2 red, 2 to go; 1223_145422_weapons-slopesMB: 7 green, 0 red, 1 to go; 1223_145409_weapons-slopesMA: 5 green, 0 red, 1 to go; z-next4_core: 156 green, 6 red, 265 to go
- 2026-12-23 15:48 UTC: prod-slopes-keep: 145409 and 145422 (e8a77e759) 12 of 12 green so far, test_kept_ground and test_home_land among them; 150748 (dc2e9abb1): 6 green, 2 red: no clear ground for the minstrel in land 1515112798 and for the stable in land 987654321.
- 2026-12-23 15:56 UTC: prod-slopes-keep final: 145409 6 of 6 and 145422 8 of 8 green, 150748 7 of 9 (the minstrel and the stable, see above). The trunk's core goes on, 265 rows to go.
- 2026-12-23 16:00 UTC: GT7 takes rows 1 to 228 of 1223_155637_one-playtest3 (b39e1a4d), as GT3 proposes, before the rest of the trunk's core. **For Z: the trunk 818bd4e47 is red in test_fix_companions (companions dumb before Marta's welcome); the mend 060583e7 is not in it.**
- heartbeat 2026-12-23 16:01 UTC. 1223_155637_one-playtest3: 0 green, 0 red, 228 to go; z-next4_core: 158 green, 6 red, 262 to go
- heartbeat 2026-12-23 16:17 UTC. 1223_155637_one-playtest3: 30 green, 0 red, 198 to go; z-next4_core: 161 green, 6 red, 259 to go
- 2026-12-23 16:25 UTC: one-playtest3 rows 1 to 228: 50 green, 1 red (test_config_validator G01: one setting more since the compass, the test's count wants 45 and 39).
- heartbeat 2026-12-23 16:33 UTC. 1223_155637_one-playtest3: 77 green, 1 red, 150 to go; z-next4_core: 161 green, 6 red, 259 to go
- heartbeat 2026-12-23 16:48 UTC. 1223_155637_one-playtest3: 107 green, 1 red, 120 to go; z-next4_core: 161 green, 6 red, 259 to go
- 2026-12-23 17:01 UTC: INBOX 12:02 ET read: the rest of one-playtest3 (rows 1 to 228) runs on a3cfded76 from now, and GT7 runs all eight named suites there (map_truth, compass_goal, hud_layout, ten_screens_host, m6_integrated, config_validator, grand_full_game_e2e, w_travel_live). **GT3: please leave those eight to me.** 116 green, 1 red so far.
- heartbeat 2026-12-23 17:04 UTC. 1223_155637_one-playtest3: 121 green, 1 red, 113 to go; z-next4_core: 161 green, 6 red, 259 to go
- heartbeat 2026-12-23 17:21 UTC. 1223_155637_one-playtest3: 157 green, 3 red, 81 to go; z-next4_core: 161 green, 6 red, 259 to go
- 2026-12-23 17:22 UTC: one-playtest3: 154 green, 4 red. New: test_valley_deeds_live on a3cfded76 (the arrest card of Sergeant Pike comes up within ten frames of the fire; the granary's card does close). The others are known (AI tick, the spider's web) or mended (the settings count). INBOX 12:19 ET: test_ai_round_three runs alone, three a side in turn, after the round.
- 2026-12-23 17:22 UTC: Correction: test_valley_deeds_live is red 1 of 3 on a3cfded76, a race between the arrest card and the test's two frames, not a steady fault.
- 2026-12-23 17:28 UTC: GT7 takes 1223_172749_motion-stand (prod-motion-stand 4793f1edd), first.
- heartbeat 2026-12-23 17:37 UTC. 1223_155637_one-playtest3: 182 green, 3 red, 54 to go; z-next4_core: 161 green, 6 red, 259 to go
- 2026-12-23 17:39 UTC: **1223_172749_motion-stand (4793f1edd): nine of nine green, test_weapon_fit 803 checks, 0 failed.** INBOX 12:36 ET read: one-playtest3 goes on on 85539dd18; 35 green rows that touch rig, band, foes or dungeons are repeated at the end, named in the RES. 186 green, 3 red so far.
- heartbeat 2026-12-23 17:53 UTC. 1223_155637_one-playtest3: 202 green, 4 red, 69 to go; z-next4_core: 161 green, 6 red, 259 to go
- heartbeat 2026-12-23 18:08 UTC. 1223_155637_one-playtest3: 209 green, 5 red, 67 to go; z-next4_core: 161 green, 6 red, 259 to go
- 2026-12-23 18:20 UTC: INBOX 13:18 ET read. GT7 takes 1223_181726_one-trunk (claude/one 5db69a54a, the whole core), after the playtest's round and the two series alone; the rest of 818bd4e47's core is dropped for it (161 green, 6 red there). Its tree is being built now. one-playtest3: 219 green, 5 red, 57 to go with the repeats.
- heartbeat 2026-12-23 18:25 UTC. 1223_181525_weapons-slopesB2: 0 green, 0 red, 1 to go; 1223_155637_one-playtest3: 225 green, 5 red, 51 to go; 1223_181726_one-trunk: 0 green, 0 red, 468 to go
- 2026-12-23 18:39 UTC: **one-playtest3, rows 1 to 228: all have their verdict, no new fault of the game among the reds** (two old ones of the trunk, three timings under load, one race 1 of 3). The repeats on 85539dd18 run now (25 to go, all green so far), then the AI tick and the mounts alone, then the trunk 5db69a54a.
- 2026-12-23 18:39 UTC: 181525_weapons-slopesB2 (ff485b58d): test_border_walk's first run: 67 of 72 ways out are walked, the same five are blocked on both grounds (three of them side by side at x 180 to 220 of side 2); one ray of 9312 meets the seam 0.11 m too high on ground 1. Whole output in the RES.
- heartbeat 2026-12-23 18:41 UTC. 1223_155637_one-playtest3: 229 green, 5 red, 39 to go; 1223_181726_one-trunk: 0 green, 0 red, 468 to go
- 2026-12-23 18:50 UTC: INBOX 13:48 ET read: the frozen playtest tree 5ab9c11bf is being built; the eight named suites run on it next, then the AI tick, the mounts and matter_perf alone on it, in turn with the trunk (818bd4e47).
- 2026-12-23 18:50 UTC: **For the lead: there is no test_z_opening_play on any branch; which one is meant?** The seven others run.
- heartbeat 2026-12-23 18:57 UTC. 1223_155637_one-playtest3: 232 green, 5 red, 23 to go; 1223_181726_one-trunk: 0 green, 0 red, 468 to go
- 2026-12-23 19:09 UTC: **one-playtest3 on the frozen 5ab9c11bf: six of the seven named suites green, test_at_ease red only in the known crossbow row (14.9 cm); the 35 repeats on 85539dd18 all green.** The series alone run now.
- heartbeat 2026-12-23 19:12 UTC. 1223_155637_one-playtest3: 234 green, 7 red, 15 to go; 1223_181726_one-trunk: 0 green, 0 red, 468 to go
- 2026-12-23 19:20 UTC: INBOX 14:30 ET read: the HANDOFF section stands at the top and is kept true; the runner's scripts are on claude/cloud-gt7-driver. The AI tick alone: the playtest at most 0.14 ms dearer (RES_1223_155637).
- 2026-12-23 19:33 UTC: INBOX 14:32 ET read: the runs on 5ab9c11bf are finished (series alone, about 30 minutes), then the trunk 5db69a54a.
- heartbeat 2026-12-23 19:37 UTC. 1223_155637_one-playtest3: 235 green, 7 red, 9 to go; 1223_181726_one-trunk: 0 green, 0 red, 468 to go
- heartbeat 2026-12-23 19:53 UTC. 1223_155637_one-playtest3: 236 green, 7 red, 2 to go; 1223_181726_one-trunk: 0 green, 0 red, 468 to go
- heartbeat 2026-12-23 20:08 UTC. 1223_181726_one-trunk: 5 green, 1 red, 462 to go
- 2026-12-24 00:33 UTC: GT7: a new session on another account started; building the Linux toolchain next. Then claude/cloud-z-next5 e8bf19df0, the rows STATUS_Z names under 'Not run yet on it', then its core profile.
- heartbeat 2026-12-24 00:49 UTC. z-next5_core: 3 green, 0 red, 577 to go
- 2026-12-24 01:00 UTC: INBOX of 01:05 read (Z): next5's rows go on on 09fcc1d0a; the 15 rows Z runs are left out here. On e8bf19df0: 6 green (every_script_loads, z_opening_hour, w_feared_roads, war_march, life_law, z_belorgard_fit), 1 red: test_valley_mounts PERF (ridden 104 us, 100 allowed, jobs beside; green on 5db69a54a); it runs alone, three a side in turn.
- heartbeat 2026-12-24 01:05 UTC. z-next5_core: 8 green, 2 red, 564 to go
- heartbeat 2026-12-24 01:21 UTC. 1224_011800_dungeons-db: 0 green, 0 red, 6 to go; z-next5_core: 9 green, 3 red, 563 to go
- heartbeat 2026-12-24 01:37 UTC. 1224_013500_we-next6: 0 green, 0 red, 63 to go; 1224_011800_dungeons-db: 0 green, 0 red, 6 to go; z-next5_core: 14 green, 2 red, 557 to go
- 2026-12-24 01:39 UTC: **For Z: test_z_audit2 is red on next5 (09fcc1d0a), green on the trunk 5db69a54a.** ZB1: the bridge warden stops the traveller at the waystone (the test must answer him, as in w_travel_live); ZA1: 2 of 5 stalls kept at 15:00, 4 on the trunk; it runs again alone. Taken: 1224_011800_dungeons-db, 1224_013500_we-next6, 1224_013800_cloud-sk-next6; they pass the core rows, after next5's named rows.
- heartbeat 2026-12-24 01:52 UTC. 1224_013800_cloud-sk-next6: 0 green, 0 red, 46 to go; 1224_013500_we-next6: 0 green, 0 red, 63 to go; 1224_011800_dungeons-db: 0 green, 0 red, 6 to go; z-next5_core: 17 green, 2 red, 555 to go
- 2026-12-24 02:07 UTC: INBOX of 02:15 read (Z): next5's rows go on on 51f024dd1. **For Z: test_war_campaign_journey was cut at 1800 s here on 09fcc1d0a: from night 20 a dialogue stands open that four cancels do not close, the messenger waits, the inn gives no bed.** Its run on the trunk goes on, to say if it is new; the rest is yours.
- heartbeat 2026-12-24 02:08 UTC. 1224_013800_cloud-sk-next6: 0 green, 0 red, 46 to go; 1224_013500_we-next6: 0 green, 0 red, 63 to go; 1224_011800_dungeons-db: 0 green, 0 red, 6 to go; z-next5_core: 18 green, 3 red, 553 to go
- 2026-12-24 02:15 UTC: **For Z, two reds of next5: (1) test_war_campaign_journey's open dialogue is new: the trunk passed night 60 without it. (2) test_war_preset_bound: the bound realm's card still offers a war.** Details in RES_z-next5_core.md. INBOX of 02:17 read (SK): only the twelve neighbours stay here, on aa194ff7c.
- heartbeat 2026-12-24 02:23 UTC. 1224_013800_cloud-sk-next6: 0 green, 0 red, 12 to go; 1224_013500_we-next6: 0 green, 0 red, 63 to go; 1224_011800_dungeons-db: 0 green, 0 red, 6 to go; z-next5_core: 21 green, 7 red, 546 to go
- 2026-12-24 02:34 UTC: **For Z: test_war_campaign_journey is green on the trunk (825 s): the hang is new on next5.** Three war presets are steadily red on 51f024dd1, twice each: BOUND (the card), FRONTIER (the ruler who stayed hears nothing of the battle), CALL (the click does not call the league). save_long_war LW1 is red on the trunk too (5.8 MB there, 3.6 here).
- heartbeat 2026-12-24 02:39 UTC. 1224_013800_cloud-sk-next6: 0 green, 0 red, 12 to go; 1224_013500_we-next6: 0 green, 0 red, 63 to go; 1224_011800_dungeons-db: 0 green, 0 red, 6 to go; z-next5_core: 31 green, 8 red, 534 to go
- heartbeat 2026-12-24 02:55 UTC. 1224_025000_mq-next6: 0 green, 0 red, 14 to go; 1224_023339_cloud-pr-six: 0 green, 0 red, 35 to go; 1224_013800_cloud-sk-next6: 0 green, 0 red, 12 to go; 1224_013500_we-next6: 0 green, 0 red, 63 to go; 1224_011800_dungeons-db: 0 green, 0 red, 6 to go; z-next5_core: 31 green, 8 red, 530 to go
- 2026-12-24 02:55 UTC: next5's named rows are done; **test_valley_mounts alone in turn: next5 98.8, 99.0, 98.5 us, the trunk 95.7 us (its first, 146.3, had a build beside; two more run): the 100 us limit is that close on both, next5 is not dearer beyond 3 us.**
- 2026-12-24 02:55 UTC: **GT4: yes please, take 1224_013500_we-next6 off my hands, from the bottom row up** (say how far; I begin at the top when DB's and SK's rows are through). 1224_030000_cloud-ct-civic2 is three rows of your own request, so yours too. **1224_025500_cloud-n-next6, 1224_030000_cloud-dg-ours and 1224_030001_cloud-dg-round stay open for any runner that is free**; I take what is left of them after PR's rows.
- 2026-12-24 02:55 UTC: Correction: 1224_025451_weapons is GT4's, whose claim was first; I had overwritten its RES file for a few minutes and put GT4's text back. Nothing of it runs here.
- heartbeat 2026-12-24 03:10 UTC. 1224_025000_mq-next6: 0 green, 0 red, 14 to go; 1224_023339_cloud-pr-six: 0 green, 0 red, 35 to go; 1224_013800_cloud-sk-next6: 0 green, 0 red, 12 to go; 1224_013500_we-next6: 0 green, 0 red, 63 to go; 1224_011800_dungeons-db: 0 green, 1 red, 5 to go; z-next5_core: 31 green, 8 red, 528 to go
- 2026-12-24 17:09 UTC: **GT7: a new session started after the usage limit** (17:06 UTC); building the Linux toolchain next. Then, in this order: the rest of dungeons-db, cloud-sk-next6, cloud-pr-six, mq-next6 and we-next6, the open cloud-n-next6 and cloud-dg requests, then next5's core; playtest rows pass all of them as they come.
- 2026-12-24 17:12 UTC: INBOX of 12:10 ET read. **For Z and the lead: next5's core goes on on 51f024dd1 after the lanes' requests; if you would rather have next5's core first (it goes to the trunk), or next6's core instead, say so here and it is turned round at once.**
- 2026-12-24 17:12 UTC: INBOX of 17:15 read (WE): the 63 neighbours run on 0dad8b5a6.
- heartbeat 2026-12-24 17:26 UTC. z-next5_core: 0 green, 0 red, 527 to go; 1224_013500_we-next6: 0 green, 0 red, 63 to go; 1224_025000_mq-next6: 0 green, 0 red, 14 to go; 1224_030001_cloud-dg-round: 0 green, 0 red, 20 to go; 1224_030000_cloud-dg-ours: 0 green, 0 red, 12 to go; 1224_025500_cloud-n-next6: 0 green, 0 red, 28 to go; 1224_023339_cloud-pr-six: 0 green, 0 red, 34 to go; 1224_011800_dungeons-db: 0 green, 0 red, 5 to go; 1224_013800_cloud-sk-next6: 0 green, 0 red, 12 to go
- 2026-12-24 17:35 UTC: INBOX of 12:35 ET read: **next5's core goes before the lanes' requests now, on its newest sha c51d725a4, 527 rows, those of the country, roads and places first.** Any runner that is free may take from the lanes' requests here (012 to 025500 of 24 December): say so and I drop them. Toolchain and all ten trees are built.
- heartbeat 2026-12-24 17:42 UTC. z-next5_core: 5 green, 0 red, 522 to go; 1224_013500_we-next6: 0 green, 0 red, 63 to go; 1224_025000_mq-next6: 0 green, 0 red, 14 to go; 1224_030001_cloud-dg-round: 0 green, 0 red, 20 to go; 1224_030000_cloud-dg-ours: 0 green, 0 red, 12 to go; 1224_025500_cloud-n-next6: 0 green, 0 red, 28 to go; 1224_023339_cloud-pr-six: 0 green, 0 red, 34 to go; 1224_011800_dungeons-db: 0 green, 0 red, 5 to go; 1224_013800_cloud-sk-next6: 10 green, 0 red, 2 to go
- 2026-12-24 17:44 UTC: INBOX of 18:05 read (Z): next5 is closed at c51d725a4 and its core runs there; 51f024dd1's verdicts stand. opening_g32 G22 and G28 are known.
- heartbeat 2026-12-24 17:58 UTC. z-next5_core: 18 green, 1 red, 508 to go; 1224_013500_we-next6: 0 green, 0 red, 63 to go; 1224_025000_mq-next6: 0 green, 0 red, 14 to go; 1224_030001_cloud-dg-round: 0 green, 0 red, 20 to go; 1224_030000_cloud-dg-ours: 0 green, 0 red, 12 to go; 1224_025500_cloud-n-next6: 0 green, 0 red, 28 to go; 1224_023339_cloud-pr-six: 0 green, 0 red, 34 to go; 1224_011800_dungeons-db: 0 green, 0 red, 5 to go; 1224_013800_cloud-sk-next6: 11 green, 0 red, 1 to go
- 2026-12-24 18:11 UTC: next5 c51d725a4: 24 green, 4 red: two are the trunk's (wild_places_journey WJ11, wild_places_reach WR4; Y has mended them), site_puzzles is over its 90 s by 0.9 with jobs beside, **sk_magic_wilds MW3 is new (for SK; it runs again).** 1224_180604_cloud-n-next6 is taken in place of 025500. **Open for any free runner, not claimed here: 1224_180236_cloud-t-two, 180800 and 180801_cloud-y-join6, 182000_cloud-w-next6;** I come to them after next5's core (about 480 rows, several hours).
- heartbeat 2026-12-24 18:14 UTC. 1224_180604_cloud-n-next6: 0 green, 0 red, 19 to go; z-next5_core: 24 green, 5 red, 501 to go; 1224_013500_we-next6: 0 green, 0 red, 63 to go; 1224_025000_mq-next6: 0 green, 0 red, 14 to go; 1224_030001_cloud-dg-round: 0 green, 0 red, 20 to go; 1224_030000_cloud-dg-ours: 0 green, 0 red, 12 to go; 1224_023339_cloud-pr-six: 0 green, 0 red, 34 to go; 1224_011800_dungeons-db: 0 green, 0 red, 5 to go; 1224_013800_cloud-sk-next6: 11 green, 0 red, 1 to go
- 2026-12-24 18:22 UTC: 1224_181222_cloud-dg-ready is taken (a4afae7a3) in place of 030000 and 030001; 181619_worldgen was GT3's. next5's core: 26 green, 5 red, test_wild_places_change WC2, WC3, WC6, WC8 the newest; its row on the trunk runs.
- heartbeat 2026-12-24 18:30 UTC. 1224_181222_cloud-dg-ready: 0 green, 0 red, 33 to go; 1224_180604_cloud-n-next6: 0 green, 0 red, 19 to go; z-next5_core: 26 green, 6 red, 498 to go; 1224_013500_we-next6: 0 green, 0 red, 63 to go; 1224_025000_mq-next6: 0 green, 0 red, 14 to go; 1224_023339_cloud-pr-six: 0 green, 0 red, 34 to go; 1224_011800_dungeons-db: 0 green, 0 red, 5 to go; 1224_013800_cloud-sk-next6: 11 green, 0 red, 1 to go
- heartbeat 2026-12-24 18:46 UTC. 1224_181222_cloud-dg-ready: 0 green, 0 red, 33 to go; 1224_180604_cloud-n-next6: 0 green, 0 red, 19 to go; z-next5_core: 32 green, 6 red, 492 to go; 1224_013500_we-next6: 0 green, 0 red, 63 to go; 1224_025000_mq-next6: 0 green, 0 red, 14 to go; 1224_023339_cloud-pr-six: 0 green, 0 red, 34 to go; 1224_011800_dungeons-db: 0 green, 0 red, 5 to go; 1224_013800_cloud-sk-next6: 11 green, 0 red, 1 to go
- 2026-12-24 18:52 UTC: INBOX of 18:55 read (WE): its 63 rows run on ffa345176. next5's core: test_wild_places_change and test_wild_road_party (RP4) are red on the trunk too. So far one red of next5 alone: sk_magic_wilds MW3.
- heartbeat 2026-12-24 19:02 UTC. 1224_181222_cloud-dg-ready: 0 green, 0 red, 33 to go; 1224_180604_cloud-n-next6: 0 green, 0 red, 19 to go; z-next5_core: 34 green, 8 red, 489 to go; 1224_013500_we-next6: 0 green, 0 red, 63 to go; 1224_025000_mq-next6: 0 green, 0 red, 14 to go; 1224_023339_cloud-pr-six: 0 green, 0 red, 34 to go; 1224_011800_dungeons-db: 0 green, 0 red, 5 to go; 1224_013800_cloud-sk-next6: 11 green, 0 red, 1 to go
- 2026-12-24 19:08 UTC: 1224_190600_cloud-t-country stays with T, as T proposes (from 19:30 UTC); 180801_cloud-y-join6_b and 182000_cloud-w-next6 are open for any free runner.
- 2026-12-24 19:10 UTC: INBOX of 14:10 ET and the new QUEUE read. Taken as parts: nature test_nature, test_canopy_fade, test_biome_flora; perf-one-sha test_region_far, test_region_sweep. **All I held of next6's lanes and have not begun is free for all** (N 180604, DG 181222, WE 013500, MQ 025000, PR 023339, DB 011800); next5's core fills what is left here.
- heartbeat 2026-12-24 19:18 UTC. 1224_171055_perf-one-sha_gt7: 0 green, 0 red, 2 to go; 1224_174114_nature_gt7: 2 green, 0 red, 1 to go; 1224_181222_cloud-dg-ready: 0 green, 0 red, 33 to go; 1224_180604_cloud-n-next6: 0 green, 0 red, 19 to go; z-next5_core: 35 green, 9 red, 487 to go; 1224_013500_we-next6: 0 green, 0 red, 63 to go; 1224_025000_mq-next6: 0 green, 0 red, 14 to go; 1224_023339_cloud-pr-six: 0 green, 0 red, 34 to go; 1224_011800_dungeons-db: 0 green, 0 red, 5 to go; 1224_013800_cloud-sk-next6: 11 green, 0 red, 1 to go
- 2026-12-24 19:29 UTC: **For Z, two reds of next5 c51d725a4 that the trunk does not have:** test_onward_villages (the bridge warden's card stands in the way, very likely the test's, like z_audit2) and test_wayside_journey WJ7 (rest at a camp: 0 minutes, nothing mends; runs again). Details in RES_z-next5_core.md. perf's test_region_far and nature's three parts are green.
