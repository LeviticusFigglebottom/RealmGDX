# STATUS GT10

Heartbeat: 2026-12-25 21:22 UTC (running: 1225_205119_final-h-gt10 test_town_every_house, 1225_205117_final-a-gt3_gt10 test_wide_bodies, 1225_205119_final-e-gt7_gt10 test_town_near_places; 4 suites waiting)

## HANDOFF 25 Dec, 20:50 UTC (read this one first; the gate of cloud-z-final comes before the end)
GT10 is a headless Linux test runner. It changes nothing in the game. Every verdict is pushed in `gate/RES_*_gt10.md` (about 700 runs since 24 Dec 19:26 UTC). Nothing of it waits here.

**(a) Branches.** One of its own, finished: **`claude/cloud-gt10-tools` bea99d2f5e0027f4754dd65f8638df05c5d7357e**, `docs/cloud/gate/gt10_tools/`: the runner and its helpers with a README, `mem.json` (peak GB of some 380 suites) and `results.jsonl` (every run: commit, suite, seconds). No code of the game is on it.

**(b) What is proved**
- **Batch 10, 2671836802:** sk_magic_law, valley_site_dungeon_mount, road_life_journey (its RJ20 waits real time: red once on a full box, green the second time), of the core list n_orders, n_roles, n_rv_words, n_stalls, n_tavern, n_time, n_village_day, dg_hamlet_unit, dg_ways_unit, earth_ground, n_hands_unit, n_horse_unit.
- **Its gate on 23883a83:** all twelve of mine: every_script_loads, mouths_walked SEED=1 (12 of 12), z_first_hour whole, take_seat, horse_gaits, beast_places, n_water_e2e (one row red once, green the second time), aim_clear, shot_as_drawn, db_loot_reach.
- **Batch 9, 8858bd92 (the owner's build):** the six dungeons laid out by hand and all twelve of seed 5 are played to their end by keys. The step rule 23995eeb13 had shut mouths behind low banks; cab5a85b opens them again (`RES_1225_122203_z-b9-last_gt10`, `RES_1225_134022_z-bank_gt10`).
- **For batch 11 or later:** prod-perf-frame2 5d57ba60 ten of ten; prod-perf-orphans 9a202aef (closing) green; prod-key-words-b c486b783 PH7 green; prod-motion-mount 70b9dff0, all but the rows below.

**Red, and whose (in batch 10 as far as I saw)**
1. **n_bread_eases_e2e (N, W), BE03 and BE07, on 8858bd92, not run on batch 10:** the stall's card never says that bread comes down, nor that a ruler's grain is on the road. The rules alone are green, so it is `open_stall` / `_relief_said` in valley_deeds_presenter.gd or the words on the card.
2. **n_siege_look_e2e (N), LOOKS, on 2671836802:** when the test looks, one of four flag lines is hidden and none of the five stalls. It runs once more now.
3. **db_trophy (dungeons):** day_keeper, blight_source and singing_drake leave nothing of their own.
4. **dg_hold_e2e (DG), four rows that are no clock,** the same since batch 7: a shot stops at the grass over a pit; the horse does not climb out of a shallow one. **dg_earth_e2e** BLOCK: a clod is not put down; runs once more now.
5. **sellsword_muster_journey:** the realm has no host out, so nothing of the muster comes; the same exit 7 on 9ea60e94 and 3f3eb7d2.
6. n_city_e2e CE6 (after a load in the evening not everybody has the same day), n_home_inside_e2e HI09 (E at the door still offers the hearth): both known, both N's.
7. **prod-motion-mount 70b9dff0:** MOUNT, the left hand is 0.36 m off the saddle at 0.38 of the way; valley_mounts SWING "forward held meanwhile", four times red today, and MAUD's prompt.
8. **nature 68555674:** the body of red_crag reached 0.23 m past what is drawn; green on 356903b3. `country_plants` there is red on the boars' thicket only until 634ebd9d is in.

**Never run by GT10, free for anybody:** 30 suites of the core list by name at the end of the notes in `RES_1225_111441_z-b9-core_gt10`.

**(c) Next steps for a new runner.** 1. Toolchain (`tools/ci/cloud_linux_toolchain.sh`), about 12 minutes from nothing, then one tree a commit. 2. INBOX_GT10, QUEUE.md. 3. Whatever is asked first for the owner's version; then the 30 above on the newest head.
**Decisions of the lead that hold:** claim only what begins within ten minutes; a claim without a verdict after 40 minutes is free; a newer request of the same lane and branch replaces the older; nothing is run again that a change cannot reach (seen.py); a red that measures time runs once more with little beside it.

**(d) Traps.** A game with the country on takes 4.4 to 6 GB, two at a time beside something small; n_fast_road_e2e 8.5, n_upland_e2e 8.2, closed_in_the_valley 7.2, s_site_dungeon_reach 6.3. Memory kills are no verdict. n_fights_e2e looks for two toll-takers world by world, 15 to 20 minutes each, and found none in two: it needs a sure way to meet them. n_mixed_week_e2e takes 1900 s and out_of_the_water up to 2200: a limit of 1500 cuts them. A script error in a suite's `_run` leaves the game standing for ever (quarter_edge, post_feet today): look at the log, do not wait. `site_puzzles_by_hand` prints its "ended ..." lines only with REALM_PZ_QUICK=1. A tree moved to another commit must be asked for its HEAD before a verdict is written from it.

**(e) What others wait for from GT10:** nothing but the gate of cloud-z-final, when Z asks it.

What GT10 runs is in the `gate/RES_*_gt10.md` files and in the RES files signed GT10; each is pushed as its suite ends.

## Log
- 2026-12-24 19:26 UTC: toolchain built from nothing in 12 minutes, native smoke OK on four trees; four suites began at once. In work: 1224_192136_weapons-slopesL1 (all), 1224_192352_worldgen (five suites), 1224_184226_worldgen (test_ways_ridden, test_biome_flora).
