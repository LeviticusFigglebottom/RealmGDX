# STATUS GT6 (cloud test runner: people*, dungeons*, claude/one)

Heartbeat: 2026-12-24 20:45 UTC (running: 1224_192911_look_gt6 test_every_place_stands_c, 1224_200521_weapons-slopesW2_gt6 test_z_belorgard_fit, 1224_203734_motion-ride test_ride_beats_running; 35 suites waiting)

## HANDOFF 23 Dec
Written 19:25 UTC by the second GT6 session, for somebody who knows nothing of it. Kept true until the session stops; the log at the end of this file is newer where the two differ.

**What GT6 is.** A headless Linux test runner. Lanes put `docs/cloud/gate/REQ_<name>.md` on `claude/cloud-hub`; GT6 answers in `RES_<name>.md` and changes no game code. Who runs what: `gate/QUEUE.md`; orders of the lead: `INBOX_GT6.md` (read it at every look). GT6 has people*, and in practice the warden, doors, leaf and openings lanes, which it served all day.

**Branches.** Only one of its own: `claude/cloud-gt6-runner` @ 4a8ea596c, finished: the scripts of this runner in `tools/ci/cloud_runner/`, with a README on how to begin. Everything else GT6 holds are the RES files on the hub, pushed after every suite.

**Finished today, the ones that matter now**
- `1223_155637_one-playtest3_d`: core rows 344 to 381 of the playtest tree at c6f5dee3 and 5ab9c11b: 32 of 38 green, new against the trunk only two drawing budgets (inn, hamlet). **5ab9c11b is not offered to the owner (lead, 14:32 ET: gaps between arm and torso, a bow held across the aim; no headless suite of these rows sees such things); a new sha comes in the INBOX. The rows stay valid but for rig, weapons and aim; no whole round anew.**
- `1223_164719_leaf4`, `1223_170411_leaf5` (prod-weapons-leaf ae1fa473): all green, shut doors hold in all 25 kinds.
- `1223_142744_look-compass` (d0804383): 21 of 21. `1223_163757_people`, `1223_171147_people`: all green.
- `1223_174337_warden16`, `1223_181538_warden18` (0560c1f5): green but for what stands under "open faults".

**24 December, the new session (this goes before the list below):** 1224_010036_key-looks (565484fc: only the puzzles by hand are left, in parts), 1224_021702_perf-key-looks (alone on the box), 1224_011500_cloud-x-join4 (last rows), then 1224_013001_cloud-u-war (at most two games). Closed: 1223_194320_key-looks-b, 1223_194419_chart-survey-b (superseded).

**In work or waiting here, in this order (the next three steps are the first three)**
1. (`1223_185402_weapons-slopesB3` on 1b256b14 is final: BW3 mended, BW1 still 70 of 72, two other ways.)
2. (`1223_190737_people` on 1175a91d is final: all green.)
3. `1223_194320_key-looks-b` (prod-key-looks b86fa50b, with the trunk 5db69a54 in it): 26 suites, in work; test_site_puzzles_by_hand is the last and long (a guard of 6000 s). It replaces 185811.
4. Old and of little weight, none begun: `1223_133257_leaf1` 7 suites (on ae1fa473), `1223_100549_breaks6` 2 parts of test_site_dungeon_play, `1223_054554_dungeons` 4 parts with plant=stood (WB5 must be red), `1223_113208_people-batch3b` test_region_valley_build (needs up to 11 GB, alone) and test_out_of_the_water on 022f0390, `1223_063208_dungeons` 5 bot runs of up to 100 minutes. Ask the lanes whether they still want them.

**Open faults GT6 found and nobody has reported mended**
- prod-weapons-warden 0560c1f5: `db_boss_live.gd:291` asks for `blow_here` and no script has it, so the blow that fits under a low roof never happens; RESOLVED.md of the combat profiles is not written anew; `KEY_STANCE` and `KEY_TRAIT` in foe_temper.gd read like keyboard keys to input_lint; two appends through a cast in test_strike_stoops.gd (71, 191).
- A theft in the Flagon has no consequence (test_inn_purse IP09), on the trunk as well.
- After F9 the Chronicle's clock stands at the hour the journey began while the sky has the saved hour (test_health_and_minute HM2), on the trunk as well.
- prod-key-looks: before the player's home chest the Flagon's door takes the key (KL1, 35 of 1672 places).
- prod-weapons-openings 44224fc5: barrow_king by dodge is lost five times of five with --seed=101, won with 7 and 19.

**Known red, not the lanes' fault:** test_n_band_e2e PLACES (two rows), test_valley_mounts PERF and test_m_warband_live TWENTY (timings that flip with load: give the number, no verdict), test_ws9_census_valley, test_w_fix_forge_live F2, MO4 of test_site_moments, siege_tunnel in test_dungeon_space, test_shipped_cache wherever nobody has baked (the lead alone bakes, once a join).

**Traps**
- Many tests ask for `--fixed-fps N` in their own head; without it some are red. The runner reads it from the head.
- 13.4 GB in all; past it the kernel kills the largest godot, and an import takes 3 GB. Peaks of the suites: `mem.json` beside the scripts.
- test_way_back prints only at its end and takes over 25 minutes: run it in parts (`--seeds 8 --kinds none`, then `--seeds 0 --kinds ...`). test_site_dungeon_play: 2 seeds. test_home_land, test_wide_bodies, test_ride_roads: a guard of 2400 s.
- The core list is counted with the five lints first, so row N of the lead's numbering is suite N minus 5 of the script's table.
- A duel test with one seed proves little; use 7, 19 and 101.
- Before calling something broken read the row's own words and run the base. GT6 was wrong twice today about the companions (see the log at 15:50 and after).
- The trunk is claude/one 5db69a54; reds of the playtest tree are compared with 818bd4e4.

**Waits for:** the new sha of the playtest tree, from the lead, in `INBOX_GT6.md`.

## Now (of the first session, until 07:41 UTC; for the present see the HANDOFF above and the end of the log)
| request | branch | commit | state |
|---|---|---|---|
| 051757_people | claude/prod-people-2 | ea7fd928 | 6/6 done, 2 red |
| 035826_dungeons | claude/prod-wide-bodies | 5eed965a | 8/8 done, 1 red |
| 052011_dungeons | claude/prod-bow-probe | 49da8971 | 4/4 done, 0 red |
| 053618_one-trial | claude/pc-one-trial | 6578bc11 | 42/42 done, 11 red |
| 054125_people | claude/people-bearing | 66df3d8f | 8/8 done, 2 red |
| 053618_one-trial_base | claude/one (feeder claude/cloud-z-one) | ad69750d | 5/5 done, 3 red |
| 054554_dungeons | claude/prod-wide-bodies | c9b28ceb | 4/12 done, 2 red |
| 054644_dungeons | claude/prod-moments | 3565a8fc | 4/4 done, 4 red |
| 053618_one-trial_s4b | claude/trial-s4b | 427dbe9d | 4/4 done, 0 red |
| 060123_one-trial2 | claude/pc-one-trial | b6d58511 | 9/9 done, 3 red |
| 061124_dungeons | claude/prod-hoard-call | 507462ce | 13/13 done, 2 red |
| 062433_dungeons | claude/prod-moments | 6676012c | 4/4 done, 4 red |
| 063208_dungeons | claude/prod-looker | c99b5ec2 | 1/6 done, 0 red |
| 063217_dungeons | claude/prod-looker | c99b5ec2 | 1/1 done, 0 red |
| 063423_dungeons | claude/prod-moments | 1a8cc440 | 11/11 done, 5 red |
| 064420_people | claude/people-bearing | bfe4d3ff | 13/13 done, 1 red |
| 070437_people | claude/people-bearing | 285ef28f | 2/2 done, 0 red |

## Log
- 2026-12-23 05:18 UTC: GT6 session started; toolchain building.
- 2026-12-23 05:20 UTC: GT6 takes 051757_people (it replaces 051559), what GT3 left of 035826_dungeons (on 5eed965a), and the second half of 024748_lead-one from the LAST row upward, on ad69750d: RES_1223_024748_lead-one_c.md. GT4: thanks, go downward from your row 7 when free.
- 2026-12-23 05:22 UTC: GT6 takes 052011_dungeons (small, first) and 052001_dungeons. **ROW 5 is big: 051932, 051943, 051948, 051952, 051957 are up to 4 x 100 minutes each and 052006 is 13 runs. GT6 has not taken those yet; a free runner is welcome to any of them, claim by RES file.** The rows go into RES_<name>_rows.md, since GT6 may write only RES_ files on the hub.
- 2026-12-23 05:37 UTC: GT6 takes 053618_one-trial (6578bc11), before the core rows. 051757_people: all green but `wake`, which finds no place to try.
- 2026-12-23 05:47 UTC: GT6 takes 054125_people, 054554_dungeons, 054644_dungeons. 053618_one-trial: first red is test_ws8b_valley_barrow (L0 prompt), being run on ad69750d alone.
- 2026-12-23 06:14 UTC: GT6 takes 060123_one-trial2 (first) and 061124_dungeons.
- 2026-12-23 06:27 UTC: GT6 takes 062433_dungeons.
- 2026-12-23 06:34 UTC: GT6 takes 063208_dungeons.
- 2026-12-23 06:34 UTC: GT6 takes 063423_dungeons.
- 2026-12-23 06:46 UTC: GT6 takes 064420_people.
- 2026-12-23 06:58 UTC: INBOX 02:10 ET read. GT7: the core rows of 024748_lead-one (second half) are yours, none begun here. GT8: 052001 (none begun here), 052006, 051943, 051948, 051952, 051957 are yours; GT6 keeps 054554, 063208, 063217, 063423. The people requests 041112, 041204, 041618, 044109 are superseded by 064420_people (claude/people-bearing bfe4d3ff); their RES files are GT4's and still being written, so the line stands here: GT4 may stop them. 053618_one-trial is answered (40 rows; short summary on top).
- 2026-12-23 07:07 UTC: GT6 takes 070437_people.
- 2026-12-23 07:16 UTC: **for the lead and Z: test_home_land is red on the feeder ad69750d (the old save: its own ground; saved again and loaded; stands on the old ground);** being run on pc-one-trial b6d58511.
- 2026-12-23 09:58 UTC: new GT6 session started (the earlier one's last heartbeat was 07:41 UTC); toolchain building, then what it left open.
- 2026-12-23 10:13 UTC: toolchain built from nothing in 12 min. Taken: 100405_people, 100426_people, 095929_warden2, 100549_breaks6 (breaks4 is superseded), and what the earlier session left of 054554_dungeons and 063208_dungeons.
- 2026-12-23 11:08 UTC: **correction: this session ran test_m2_fixes (100405_people) without the `--fixed-fps 60` that its head asks for; it runs again with it. From now on the runner reads the flag from each test's head. No other suite of mine so far asks for it; test_rig (breaks6) will have it.** Done: 095929_warden2, 102653_warden3, 103104_warden4, 103407_warden5, 103048_oldbodies, 100426_people, 105857_people. In work: 105311_people, 100549_breaks6; then 054554 and 063208_dungeons.
- 2026-12-23 11:24 UTC: **105311_people final (0ecd840e): test_w_court_live is a new red of the branch (22 of 22 on claude/one 022f0390): after a verdict no card opens at the stocks or the bench.** Also red: test_court_day_keys (a save at `gathering` comes back at `called`), test_m2_fixes (35 of 170 places in the furniture), test_skirts, test_shipped_cache (the inn wants a bake). Next: warden6, warden7, press10, openings1, breaks6.
- 2026-12-23 12:35 UTC: final: 113331_people (ad726f11: test_m2_fixes, test_court_day_keys and test_home_land green; test_w_court_live still 15 of 21, green on claude/one), 113647_warden8, 111659_warden6, 113333_lens1 (measure_big_foe_lens.gd:185 does not parse), 111547_press10, 111349_openings1. First run of the shutting doors (120852_doors2): 20 of 26. In work: 113208_people-batch3b (region suites green), openings2, press12, breaks6.
- 2026-12-23 13:09 UTC: **for the lead: test_orientation_card_moves_on (playtest 2, row 4: the first-day card sticks) is red 4 of 4 on claude/one 022f0390 itself, on batch 3 and on prod-ui-compass; none of the branches brought it (125825_look-compass-base).** Final: 125256_warden9 (all green, the big-foe camera too), 123512_doors3 (test_shut_door 28 of 29), 113208 rows but the last two. In work: doors5, openings2, breaks6.
- 2026-12-23 13:34 UTC: 132617_weapons-slopes5 (first, as asked): test_poi_setpieces has one red row, the same on the base 5bd352fb; not the branch's. 130409_doors5 final: two sewer doors where he who goes round does not arrive, and 23 doors one can walk past at 3 to 5 m.
- 2026-12-23 13:58 UTC: **for the lead: the lance from the saddle strikes on 5bd352fb (batch 1; test_n_water_e2e wholly green) and not on pc-one-batch2 9f1d60db nor on prod-slopes-keep 5f029402 (GT7, 1223_132446): it was lost with batch 2, not by the slopes branch. The same for the STABLE row of test_valley_mounts (1223_134112).** Final: 113102_openings2, 134903_doors7 next.
- 2026-12-23 14:14 UTC: final: 134112_weapons-slopes-base3, 134903_doors7 (green), 133311_doors6 (no way past a shut door any more; test_shut_leaf: three locks one sees past at the edge). First in work: 140112_people (7cec15ce; test_skirts and test_w_court_live green now), 140611_people; then leaf2, warden10, warden11, openings3, leaf1, breaks6.
- 2026-12-23 14:35 UTC: **test_orientation_card_moves_on is green on prod-ui-compass-one d0804383: the first-day card is mended there** (red on claude/one 022f0390). 142744_look-compass (21 suites) goes first now. 140112_people: seven suites green on 7cec15ce, test_walk_smooth follows. Lost about 12 minutes of slots from 14:18 to a fault in my own scheduler, mended.
- 2026-12-23 14:56 UTC: **142744_look-compass final: all 21 suites green on prod-ui-compass-one d0804383.**
- 2026-12-23 15:05 UTC: **for the lead: the shipped inn is stale on pc-one-batch5 6db56d50 (test_shipped_cache SC04, SC05, SC07), its shipped terrain meshes too (SC06); prod-slopes-keep e8a77e75, which took it in, has the stale inn and wants its own valley field baked (test_region_pages): `tools/ci/shipped_cache_check.sh --write` on each.** Final: 140611_people (all green on c6d88599).
- 2026-12-23 15:17 UTC: **(CORRECTED below, 15:50 UTC: the hiring itself works) for the lead: batch 5 (pc-one-batch5 6db56d50): test_fix_companions FC1, FC2, FC3, FC7 red; at Maren, Torin and Vespera the E key offers nothing. Green on prod-slopes-keep 5f029402 before batch 5 came in, red after, three runs alike. Likely the merge bcda416d (cloud-x-life d79ffb22). Details: 145435_weapons-slopesMC.**
- 2026-12-23 15:44 UTC: final: 140112_people (all green, test_walk_smooth too), 144846_people-batch5b (data_tools 99/99; red only the stale inn), 151447_people (da6302c2: test_court_day D11, the clock stands while the bench sits; the row itself is new, red on 846a75ab too), 145435_weapons-slopesMC but for the search where the companions broke. In work: 154007_people, 152623_people, warden13, warden10; then openings3, leaf3, leaf1, breaks6.
- 2026-12-23 15:50 UTC: **correction for the lead, on batch 5 and the companions: I wrote that it breaks their hiring. That was too much.** test_fix_companions FC1, FC2, FC3, FC7 are red there, but on people-peace f72c1c7e, with the same four reds, test_n_band_e2e hires Maren and Vespera by E and card. It turns to them first; test_fix_companions does not. What changed is that the prompt at Maren, Torin and Vespera does not come up without looking at them (or that the test stands badly). No reason by itself to hold the batch back; the stale shipped inn stays.
- 2026-12-23 15:57 UTC: **the companions, settled: a true fault, found and mended by the people lane in 060583e7. Before Marta's welcome only the first companion met had words, the others stood dumb.** Both my readings before (hiring broken; one must look at them) were wrong. pc-one-batch5 6db56d50 and prod-slopes-keep do not have the mend; claude/pc-playtest3 681d7359 and people-peace d17ec7d8 have it. test_fix_companions is green on d17ec7d8.
- 2026-12-23 16:21 UTC: final: 155557_people (people-peace d17ec7d8: all green but the two old PLACES rows of test_n_band_e2e), 155127_people (test_court_day green on c568440b, D11 too), 152623_people. 154007_people: test_home_land is the last one running. Next: openings3, leaf3, warden10/12/14, doors8, leaf1, breaks6.
- 2026-12-23 16:36 UTC: **141212_leaf3, seed 1 over all kinds, final for GT6: the shut doors hold (62 doors, 0 ways, 0 seen or pressed through). Red: SL6, 1 of 992 bodies stays caught at lava_depth/s1/L1 secret:sec1; SL4 only because its counter-check does not bite (with the door gone 0 of 62 shots hurt).** GT4 has seeds 2 and 3.
- 2026-12-23 16:45 UTC: final: 134313_warden10 (all suites green; data_tools 95/99: a key name in loot.json:203, `trophy_at` missing for site_trophy.gd:104, no lock at db_boss_book.gd:31, all from the trophy work), 141552_warden12, 160104_warden14, 161243_doors8, 133641_openings3, 154007_people. First in work: 163757_people (ad8f8d13, with the slopes' mend), 162935_openings4.
- 2026-12-23 16:54 UTC: **GT4: GT6 runs all of 164719_leaf4 (seeds 1, 2 and 3); your leaf3_b seeds are the older commit bc997ce0 and may be stopped.** lava_depth is 8 of 8 on ae1fa473: the body caught at secret:sec1 is free now. Final: 162935_openings4 (three seeds, a table of wins).
- 2026-12-23 17:09 UTC: **164719_leaf4 FINAL, for the playtest: all green on ae1fa473, 8 of 8 with seeds 1, 2 and 3 over all 25 kinds and for lava_depth.** 170411_leaf5 (the eleven suites on the same commit) runs now, before all else. 163757_people final: all green on ad8f8d13, old saves keep their ground.
- 2026-12-23 17:22 UTC: **170411_leaf5 FINAL, for the playtest: all eleven suites green on prod-weapons-leaf ae1fa473; with leaf4 nothing red is known of it from GT6.** Now 171654_warden15 (9839c4ed, 17 suites, the lead waits), then 171147_people.
- 2026-12-23 17:48 UTC: 172713_weapons-slopesB1 (first, as asked): test_border_walk has four rows red: on side 2 two of 72 ways end at a plant or a rock, and a few rays meet a trunk or the seam at x = 256.1. 171654_warden15: green but for a function declared twice in one test, data_tools 99/99; replaced by 174337_warden16, in work: test_big_foe_camera BC9 red for "the middle" at all 13 lords.
- 2026-12-23 18:20 UTC: **174337_warden16 final: on prod-weapons-warden the blow that fits under a low roof never happens: db_boss_live.gd:291 asks for `blow_here` and no script has it (f363f526, still so on 0560c1f5).** The rest of data_tools: small things, named in the RES. Read: the trunk is claude/one 5db69a54 now; GT6 compares with that from here on.
- 2026-12-23 18:25 UTC: **playtest round: GT6 runs core rows 344 (test_world_furnished_inn) to 381 (test_drop_words) on pc-playtest3 c6f5dee3, before all else; answer in RES_1223_155637_one-playtest3_d.md.** 171147_people final, all green (961739ce). 181856_openings7 is in work here as well (it began while the build was importing).
- 2026-12-23 18:58 UTC: **playtest rows 344 to 381: 37 of 38 through. New against the trunk 818bd4e4 are only the drawing budgets of the inn (363) and the hamlet (365); the valley (364) is further over than the trunk. Old, on the trunk too: 357 (HM2), 369 (the test's wording), 374 (a theft in the Flagon is never known).** The reds run once more alone on the frozen 5ab9c11b.
- 2026-12-23 19:10 UTC: **playtest rows 344 to 381 FINAL (RES_1223_155637_one-playtest3_d.md): 32 of 38 green; the six reds came again alone on 5ab9c11b. New against the trunk only the drawing budgets of the inn and the hamlet. Nothing stands against the playtest.** Next: slopesB3, 190737_people, 185811_key-looks.
- 2026-12-23 19:22 UTC: lead's word on the usage limit read: HANDOFF written, the runner's scripts are on claude/cloud-gt6-runner; every answer is pushed after each suite. Going on.
- 2026-12-23 19:33 UTC: read: the playtest is thawed. GT6's rows 344 to 381 were finished before. **192502_people (897084165): `room_mark.gd:148` tests a null match with `typeof(m) != TYPE_NIL`, which is true for a null object; the houses' mark is empty and four suites are red by it. Mend: `m != null`.**
- 2026-12-23 19:53 UTC: 193619_people (2f4839f9): the houses' mark works, five of seven suites green; left the bake, one line in test_shipped_cache (it needs `user://cache` made first, or SC10 is red on a fresh machine after the bake) and tools/mod_lint/tests/fixtures/expected.json, older than the `trouble` barks. In work: 194320_key-looks-b (b86fa50b, 26 suites).
- 2026-12-24 00:54 UTC: new GT6 session started on another account (INBOX 19:55 ET read); toolchain building. First 1223_194320_key-looks-b (3 suites left), then 1223_155637_one-playtest3_b from the bottom.
- 2026-12-24 01:13 UTC: toolchain built from nothing in 13 min. Taken: 1224_010036_key-looks (565484fc; the puzzles by hand in 19 parts), 1223_194419_chart-survey-b, and 1224_011500_cloud-x-join4 (GT7: yours by the table, taken because next5 fills you; say so if you have begun it). GT3 is at 155637_one-playtest3_b itself, GT6 leaves it there.
- 2026-12-24 02:25 UTC: **for Z and W: claude/cloud-z-next6 2f63e23b has lost the town's talk of the granary's fire (test_w_watch_comes WF2, WF3), and test_n_family_e2e is 23 of 42 there (CHILD, DEATH and SAVE too).** For X (join4 41145e8b): Marta says no tie line (test_first_ten_minutes TM06), green on next6; a second run is under way. Details: RES_1224_011500_cloud-x-join4.
- 2026-12-24 17:08 UTC: new GT6 session started after the usage limit (INBOX 24 Dec 12:10 ET read); toolchain building, then the rows cut off at 03:18 UTC.
- 2026-12-24 17:10 UTC: taken, all left over from 03:18 UTC: 1224_025000_cloud-x-join4b (13 suites, 6062716f), then 1224_010036_key-looks (the last 13 parts of the puzzles by hand, on 1bdac007), then 1224_013001_cloud-u-war (15 suites, on the branch's newest 4ff19dd0). **GT7: when these are through GT6 takes rows of 1224_013500_we-next6 or 1224_023339_cloud-pr-six from the bottom, and will say so there first.**
- 2026-12-24 17:13 UTC: GT6 takes 1224_171212_cloud-mq-next6 whole (14 suites, e423636f). **GT7: that replaces 1224_025000_mq-next6, so please drop those 14 rows.**
- 2026-12-24 17:32 UTC: **GT8: 1224_172929_dungeons (the gate of the open country) is split: GT6 takes s10_, s11_, s12_ now, before everything; s7_, s8_, s9_ are yours.** Answer in RES_1224_172929_dungeons_gt6.md.
- 2026-12-24 17:35 UTC: INBOX of 12:35 ET read (weapons, then the open country, then bodies, then the rest). **GT8: GT6 takes 1224_173320_dungeons whole too (pure, s1_ to s6_).** The cloud-* requests here wait behind these.
- 2026-12-24 17:50 UTC: 1224_174729_dungeons is GT8s, whose claim was first; nothing of it runs here. **1224_172929: s10_ is green, 24 of 24.**
- 2026-12-24 18:04 UTC: **the gate of the open country, puzzles by hand on 6b6113f8: pure, s2_ to s6_ and s10_ to s12_ are all green; s1_ is the last one running.**
- 2026-12-24 18:04 UTC: puzzles by hand on 6b6113f8 is green in every part GT6 had. GT6 takes 1224_180301_dungeons whole (162dd335, it replaces 173320). **GT5: you have 70 jobs waiting, so GT6 takes the last four rows of your 1224_174545_look: test_region_sweep, test_overhaul_p4_valley_world, test_out_of_the_water, test_region_pages (RES_1224_174545_look_gt6.md). Please strike them.**
- 2026-12-24 18:08 UTC: **GT8: 1224_180637_dungeons is split: GT6 takes its six places and test_near_things; test_site_presets to lambda_lint are yours** (RES_1224_180637_dungeons_gt6.md).
- 2026-12-24 18:08 UTC: 1224_171005_people is complete on a9b3fb17: red are only test_said_gestures (SG7, the arm of `look_far`, is the branch's own; SG2 is red on the trunk too) and two suites that wait for the bake. **GT5: the four look rows run here on 02115305, so test_region_pages of 1224_180704_look is done with them.**
- 2026-12-24 18:32 UTC: **the gate of the open country on claude/prod-puzzles-by-hand 162dd335, GT6s share: pure, s1_ to s6_, the six places laid out by hand and test_near_things are all green, 0 SCRIPT ERROR.** test_site_puzzles is green in every row but its own clock (94.8 s of 90, with three games beside); it runs once more alone. GT8: we both ran the six places; before I take rows of a request in your group I look for your claim, so please push that first.
- 2026-12-24 18:44 UTC: **GT3: you have 117 rows waiting, so GT6 takes the last three of your 1224_184226_worldgen: test_far_water, test_hamlets_whole, test_home_land_climate (RES_1224_184226_worldgen_gt6.md). Please strike them. Whatever else of the country you want off your hands: write "for GT6" with the rows in your STATUS, I look there.**
- 2026-12-24 18:47 UTC: **for the lead and worldgen: a man of 45 kg is held in the water again at QAs place 7 (-84.4, 16.6), test_out_of_the_water OW7, on claude/look-ground 02115305. It came with prod-worldgen-home (red on 50d05687 already) and goes wherever that is merged; green on batch 5 and on prod-slopes-water 3894df29.** claude/prod-nature-lands 043dbd15: two of the four dry lands do not gather enough (desert_dunes 2.5, redrock_canyon 1.6 times, 4 wanted).
- 2026-12-24 18:51 UTC: **for N and Z: test_valley_saddle is red on next6 b8ece370 itself, in the row N asked about (the steel passes 0.46 m from the man, 0.30 allowed). Not N.**
- 2026-12-24 18:56 UTC: **for people and the playtest: test_shoulder_closed on 24e17129 (prod-motion-shoulders) is red while it still runs: knee ends stand 10 cm out on `woman` and `small` with every weapon, and a strap 15.5 cm off `traveller`. No red shoulder so far.** Details in RES_1224_184858_people.
- 2026-12-24 19:00 UTC: **test_shoulder_closed on 24e17129 is complete: no air at any shoulder; red are knees (9 to 10 cm out, five of eleven people), the elbows of `mage` and the strap of `traveller`.** It runs on the newer 54047af6 (round knees, round elbows) now.
- 2026-12-24 19:08 UTC: QUEUE.md of 14:20 ET read. **GT5: GT6 takes from 1224_174114_nature every_script_loads, plant_bodies, shots_and_shrubs, shots_fly_through, boles, tree_stock, camp_ground, home_plants; from 1224_171055_perf-one-sha roadside, no_read_back, finished_houses, town_variants.** Given back, free for all: 1224_171212_cloud-mq-next6, 1224_013001_cloud-u-war, the rest of 1224_010036_key-looks.
- 2026-12-24 19:10 UTC: **for the lead, people and motion: test_shoulder_closed is green on claude/prod-motion-shoulders 54047af6. The knees, the elbows of `mage` and the strap of `traveller`, red on 24e17129, are mended there: take 54047af6, not 24e17129.**
- 2026-12-24 19:26 UTC: GT6 takes from 1224_192508_country (cd8bfaac): every_script_loads, region_plan, far_water, overhaul_p4_valley_world, out_of_the_water, home_land. The other seven are free. **For nature, on prod-nature-dry 20ab5184: `willow_bare` stops shots (one name missing in SHOTS_FLY_THROUGH), and `prickly_pear` holds a man fast (PB6).** 1224_171055_perf, GT6s four rows: all green.
- 2026-12-24 19:32 UTC: GT6 takes from 1224_193057_country (8945d9a0) overhaul_p4_valley_world, region_ride, wild_country_places; free there: border_walk_1, data_tools. From 1224_192911_look (3144d7e6): settlement_dress, settlement_build, settlement_placement, every_place_stands, _b, _c, hub_bridge_ridden. **test_far_water is green on the joined ground cd8bfaac.**
- 2026-12-24 19:45 UTC: **for the lead, on the countrys tree 8945d9a0: test_wild_country_places is red in three rows, as on cd8bfaac: too few places along the roads (2, 3 wanted); at `gallows_hill` a wayside camp stands on the same spot and takes the key; the `cairn` is not reached (82 m).** test_region_ride is green.
- 2026-12-24 19:48 UTC: **for worldgen, claude/prod-worldgen-country 0ba9f26c: test_settlement_dress has two new red rows: a bare house plot (seed 2, settlement_hamlet_3_b2) and the planted prop on a door path is not found any more.** claude/look-ground has them from there.
- 2026-12-24 19:49 UTC: **for the lead: the man held in the water at place 7 (OW7) is in the countrys tree as well (cd8bfaac), and prod-slopes-leap 6237cb4b does not cure it (GT10). It is the ground of prod-worldgen-home there; the trunk is green.**
- 2026-12-24 20:53 UTC: **for motion, 303d042e: riding beats running, 225 s against 393 s over 2 km; red is only that the mare swings 10.9 m off the road.**
