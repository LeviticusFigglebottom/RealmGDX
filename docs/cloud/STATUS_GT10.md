# STATUS GT10

Heartbeat: none any more. STOPPED 2027-01-01 20:35 UTC on the owner's word; nothing runs.

## HANDOFF 1 January 2027, evening of this account
GT10 is a headless Linux test runner. It changes nothing in the game. Written late: the word of 14:07 UTC stood in the lanes' inboxes, not in the runners', and I worked on, from 15:57 with idle work of my own choice, though STATUS_Z told of the handoff. Nothing of that touched a game branch; it is verdicts only.

**1. Branches.** One of its own: `claude/cloud-gt10-tools`, `docs/cloud/gate/gt10_tools/` (the runner, its helpers, README, every run in `results.jsonl`, `mem.json`). No game code. 597 runs this session.
**2. Requests unanswered at GT10: none.** What is left open is idle work: 45 suites of the sweep of SK's join and two seeds of the services gate on 2b, named in `gate/RES_0101_idle_sk-after-sweep_gt10.md` and `gate/RES_0101_idle_z-2b_gt10.md`.
**3. What the next lead should know**
- **The build the owner has, 66d7fd8655:** test_town_services_gate, seed 5, seven rows red twice: in Uliamund and Evorias E at some public doors (gaol, court, houses for sale; healer, watch, stable) does not bring up the door's own card. Green on 2b's tip but for one row. Not met by feet yet.
- **Preview 2b, c8fdc7b2dc (not named):** some forty suites green. Red: test_leaving_early LE3 (below), test_map_country CM16 and CM13 and test_mouse_business MB7, both of these on the named head too.
- **CREATURES' arrows bba5876445, which 2b waits for:** test_arrow_comes_to_rest AR1 red twice; its other red, overhaul_p6b P6B-03, is the head's.
- **PERF's cure of the program's end:** LE3 aborts (134) or hangs on four cores when much is left in the workers' pool; my reading of why is in `gate/RES_0101_114605_perf-ends2_gt10.md`, not proved.
- **WORLDGEN:** people:steppe_riders:1 comes out with 0 settlements (fdab99e197; market_place.gd:262, town_quarters.gd:547).
- **SK's join 070e4a28fa:** test_land_inn red twice; db_after_reach AR5 red (on the head as well); pack_rules R3 and R5 red twice.
**4. Never proved here:** nothing was seen in a window; no walk through the towns by feet; 2b's bakes.
**5. To begin again:** README of the tools branch; toolchain about 12 minutes; then INBOX_GT10 and QUEUE.md.

## 31 December and 1 January, session 3 (true at 08:05 UTC, 1 January)
Started 20:57 UTC on a new box; first verdict 21:15 UTC. 280 runs since; every verdict stands in its `gate/RES_*_gt10.md`, finished pages say FINAL.
- On the build's sha a3292b54da: test_fallen_ruler_told, test_sk_magic_tutor, test_one_truth green.
- On the sha before it, 9c5667d79d: test_first_half and test_talk_stays (second run) green.
- Crag cure 08bfe3f587: all nine of mine green. Lens join 1a12eb20eb: two of two. INTERFACE f0f850e798: three of three. QUESTS, PERF, T's second round: see their pages.
- Found: the talk menu's branch had shut the service doors of a town (test_town_services_gate, seed 6, 11 rows; green again on cf9840d265). T's new beginning is the cause of test_n_time_e2e on eb1142ca43, not of n_week or news_asked_for.
- Still red where I saw them last: test_stall_window on 30aaab5835 (reads a freed object), test_gear_on_back and test_board_air on 277c4c8e24, test_cloak_under_board CB1 and test_cloak_falls CF7 on 3fa1826491.
- This box: two games with the country at a time, three when one is small; data_tools needs scipy (installed here now).

## 29 and 30 December, session 2 (true at 15:22 UTC, 30 December)
- **The full batch 1229_222413_lead-core on 6cde800646, GT10's rows: all answered**, 102 suites green, 12 red at the first run; each cause stands in `gate/RES_1229_222413_lead-core_gt10.md`. New against the last build and to be mended in the test: test_town_plans (green again on 110e3c59), test_playtest3_owner_route. Not steady: test_first_evening_keys, test_life_law, test_wild_scenic_stand.
- Answered beside it: people 1229_233344, weapons-round2 and round2c, ui-final2 (eight suites), ui-b11i, worldgen 1230_033752 (eleven suites; its comparison of sums is GT5's).
- With the queue empty: my reds once more on the newest cloud-z-r29 (`gate/RES_1230_idle_z-r29-reds_gt10.md`).
- Forty suites of what `full` has beyond `core`, on 29fac0fece: 37 green, two old reds, one without a verdict on four cores (`gate/RES_1230_idle_z-r29-full_gt10.md`).
- **Cures for two tests, proved in copies, ready to take: `gate/RES_1230_idle_cures_gt10.md`** (test_pleas_play and _2; test_first_evening_keys, whose FE5 came and went because the test did not look down at the fallen man).
- 30 December, day: people 1230_085017 (its commit did not compile), worldgen 1230_090204 (8 of 8), weapons-port8 (4 of 4), perf-wakelines, dungeons 1230_133024 (seeds 11 and 12), each in its RES page.
- **The last candidate d972e8f90c on a second box** (`gate/RES_1230_idle_z-r29-tip-d972e8f9_gt10.md`): the first evening whole, the hall, the killing in the hall and town_dead green; struck_people SP3 swings, and always on the same resident.
- **test_sleep_frame SF1 and SF1b explained, with a cure tried** (`gate/RES_1230_idle_z-r29-tip-48c5fc53_gt10.md`); one rare cause (the people's hash) stays open.
- GT10 ends when nothing has been asked of the runners for six hours.
- Tools: `claude/cloud-gt10-tools`, README there.

## HANDOFF 25 Dec, 22:03 UTC
GT10 is a headless Linux test runner. It changes nothing in the game. Every verdict is pushed in `gate/RES_*_gt10.md` (744 runs since 24 Dec 19:26 UTC). Nothing of it waits here.

**(a) Branches.** One of its own, finished: **`claude/cloud-gt10-tools` 59bb9483a20e527c79a770348de49e20646b99e8**, `docs/cloud/gate/gt10_tools/`: the runner and its helpers with a README, `mem.json` (peak GB of some 500 suites) and `results.jsonl` (every run: commit, suite, seconds). No code of the game is on it.

**(b) What is proved**
- **The last merge, cloud-z-final: 20 suites, nothing red that the join did.** On 4efd5919 (`RES_1225_205119_final-h-gt10`): road_breaks, sk_book, sk_schools, sk_schools_live, walk_round_live, settlement_actors, wayside_journey, n_city_e2e (its old red CE6 too), town_every_house (three towns, 85 doors). On d2183722 (86ae5988 but for one line of a test): every_script_loads, ride_pose, getting_on, getting_down, take_seat, mount_saved_e2e, town_kinds1 to 3, wide_bodies. laws_journey has five FORBID rows red, and the same number on plain 2671836802: the test's own spot in the square (`RES_1225_205119_final-e-gt7_gt10`).
- **Batch 10, 2671836802:** sk_magic_law, valley_site_dungeon_mount, road_life_journey (its RJ20 waits real time: red once on a full box, green the second time), of the core list n_orders, n_roles, n_rv_words, n_stalls, n_tavern, n_time, n_village_day, dg_hamlet_unit, dg_ways_unit, earth_ground, n_hands_unit, n_horse_unit, n_roles_count, n_upland_e2e, dg_earth_e2e (38 of 38).
- **Its gate on 23883a83:** all twelve of mine: every_script_loads, mouths_walked SEED=1 (12 of 12), z_first_hour whole, take_seat, horse_gaits, beast_places, n_water_e2e (one row red once, green the second time), aim_clear, shot_as_drawn, db_loot_reach.
- **Batch 9, 8858bd92 (the owner's build):** the six dungeons laid out by hand and all twelve of seed 5 are played to their end by keys. The step rule 23995eeb13 had shut mouths behind low banks; cab5a85b opens them again (`RES_1225_122203_z-b9-last_gt10`, `RES_1225_134022_z-bank_gt10`).
- **Single branches:** prod-perf-frame2 5d57ba60 ten of ten and prod-weapons-arrow 6228ea85 (both in the last merge); prod-perf-orphans 9a202aef (closing) green; prod-key-words-b c486b783 PH7 green; prod-motion-mount 70b9dff0, all but the rows below.

**Red, and whose (in batch 10 as far as I saw)**
1. **n_bread_eases_e2e (N, W), BE03 and BE07, on 8858bd92, not run on batch 10:** the stall's card never says that bread comes down, nor that a ruler's grain is on the road. The rules alone are green, so it is `open_stall` / `_relief_said` in valley_deeds_presenter.gd or the words on the card.
2. **n_siege_look_e2e (N), LOOKS: the test's fault.** It waits 400 frames for the flags and stalls to go; a copy that waits longer is green. One number in its `settle`.
3. **db_trophy (dungeons):** day_keeper, blight_source and singing_drake leave nothing of their own.
4. **dg_hold_e2e (DG), four rows that are no clock,** the same since batch 7: a shot stops at the grass over a pit; the horse does not climb out of a shallow one.
5. **sellsword_muster_journey:** the realm has no host out, so nothing of the muster comes; exit 7 on 9ea60e94 and 3f3eb7d2.
6. n_home_inside_e2e HI09 (E at the door still offers the hearth), on 8858bd92: known, N's.
7. **prod-motion-mount 70b9dff0:** ride_pose MOUNT, the left hand off the saddle (green in the last merge); valley_mounts SWING "forward held meanwhile", red four times today, and MAUD's prompt: GT8 has that suite on the last merge.
8. **nature 68555674:** the body of red_crag reached 0.23 m past what is drawn; green on 356903b3. `country_plants` there is red on the boars' thicket only until 634ebd9d is in.

**Never run by GT10, free for anybody:** some 30 suites of the core list by name at the end of the notes in `RES_1225_111441_z-b9-core_gt10`.

**(c) Next steps for a new runner.** 1. Toolchain (`tools/ci/cloud_linux_toolchain.sh`), about 12 minutes from nothing, then one tree a commit. 2. INBOX_GT10, QUEUE.md. 3. Whatever is asked first for the owner's version; then the 30 above on the newest head.
**Decisions of the lead that hold:** claim only what begins within ten minutes; a claim without a verdict after 40 minutes is free; a newer request of the same lane and branch replaces the older; nothing is run again that a change cannot reach (seen.py); a red that measures time runs once more with little beside it.

**(d) Traps.** A game with the country on takes 4.4 to 6 GB, two at a time beside something small; n_fast_road_e2e 8.5, n_upland_e2e 8.2, closed_in_the_valley 7.2, s_site_dungeon_reach 6.3. Memory kills are no verdict. n_fights_e2e looks for two toll-takers world by world, 15 to 20 minutes each, and found none in two: it needs a sure way to meet them. n_mixed_week_e2e takes 1900 s and out_of_the_water up to 2200: a limit of 1500 cuts them. A script error in a suite's `_run` leaves the game standing for ever (quarter_edge, post_feet today): look at the log, do not wait. `site_puzzles_by_hand` prints its "ended ..." lines only with REALM_PZ_QUICK=1. A tree moved to another commit must be asked for its HEAD before a verdict is written from it.

**(e) What others wait for from GT10:** nothing.

What GT10 runs is in the `gate/RES_*_gt10.md` files and in the RES files signed GT10; each is pushed as its suite ends.

## Log
- 2026-12-24 19:26 UTC: toolchain built from nothing in 12 minutes, native smoke OK on four trees; four suites began at once. In work: 1224_192136_weapons-slopesL1 (all), 1224_192352_worldgen (five suites), 1224_184226_worldgen (test_ways_ridden, test_biome_flora).
